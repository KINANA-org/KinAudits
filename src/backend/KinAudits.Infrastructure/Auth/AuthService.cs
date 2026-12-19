using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using KinAudits.Application.Auth;
using KinAudits.Application.Common;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Infrastructure.Auth;

public sealed class JwtOptions
{
    public const string Section = "Jwt";
    public string Issuer { get; set; } = "RetailAudit";
    public string Audience { get; set; } = "RetailAudit";
    /// <summary>HMAC-SHA256 signing key, at least 32 characters. Set per environment in appsettings.{Env}.json on the IIS server.</summary>
    public string SigningKey { get; set; } = "";
    public int AccessTokenMinutes { get; set; } = 30;
    public int WebRefreshTokenDays { get; set; } = 7;
    public int MobileRefreshTokenDays { get; set; } = 30;
}

public sealed class AuthService(
    KinAuditsDbContext db,
    UserManager<ApplicationUser> users,
    SignInManager<ApplicationUser> signIn,
    IOptions<JwtOptions> jwtOptions,
    IOptions<MobileOptions> mobileOptions,
    IClock clock,
    ILogger<AuthService> log) : IAuthService
{
    private readonly JwtOptions _jwt = jwtOptions.Value;

    public async Task<AuthResponse> LoginWebAsync(LoginRequest request, CancellationToken ct)
    {
        var user = await CheckPasswordAsync(request.UserName, request.Password);
        await EnsureActiveAsync(user, ct);
        var profile = await BuildProfileAsync(user, ct);

        // The legacy web apps only let Admins/Operator into /Admin and Admins/Client into /ClientSite.
        // Surveyor-only accounts have no web UI.
        if (!profile.Roles.Any(r => r is Roles.Admins or Roles.Operator or Roles.Client))
            throw new ForbiddenException("This account has no access to the web portal.");
        if (profile.Roles.Contains(Roles.Client) && profile.CustomerId is null)
            throw new ForbiddenException("This client account is not linked to an active customer.");

        return await IssueAsync(user, profile, AuthClient.Web, ct);
    }

    public async Task<AuthResponse> LoginMobileAsync(MobileLoginRequest request, CancellationToken ct)
    {
        // MOB rule: version check happens before anything else is returned (legacy NOT_UPDATED response).
        EnsureMobileVersion(request.AppVersion, mobileOptions.Value);

        var user = await CheckPasswordAsync(request.UserName, request.Password);
        await EnsureActiveAsync(user, ct);
        var profile = await BuildProfileAsync(user, ct);

        // MOB rule: login succeeds only when the user is linked to an employee with a non-empty name.
        if (profile.EmployeeId is null || string.IsNullOrWhiteSpace(profile.EmployeeName))
        {
            log.LogWarning("Mobile login refused for {UserName}: no linked employee", request.UserName);
            throw new ForbiddenException("This account is not registered as a surveyor.");
        }

        return await IssueAsync(user, profile, AuthClient.Mobile, ct);
    }

    public static void EnsureMobileVersion(string? appVersion, MobileOptions options)
    {
        if (!string.Equals(appVersion?.Trim(), options.RequiredAppVersion, StringComparison.Ordinal))
            throw new BusinessRuleException("MOB-VERSION", "Please update the application to the latest version.");
    }

    public async Task<AuthResponse> RefreshAsync(string refreshToken, CancellationToken ct)
    {
        var hash = Hash(refreshToken);
        var stored = await db.RefreshTokens.SingleOrDefaultAsync(t => t.TokenHash == hash, ct)
                     ?? throw new ForbiddenException("Invalid session.");

        if (!stored.IsActive(clock.UtcNow))
        {
            // Reuse of a rotated token => possible theft: revoke the whole family for this user/client.
            if (stored.ReplacedByHash is not null)
                await RevokeAllAsync(stored.UserSecId, stored.ClientType, ct);
            throw new ForbiddenException("Session expired. Please sign in again.");
        }

        var user = await users.FindByIdAsync(stored.UserSecId) ?? throw new ForbiddenException("Invalid session.");
        if (await users.IsLockedOutAsync(user)) throw new ForbiddenException("Account is locked.");
        await EnsureActiveAsync(user, ct); // D-14: deactivation also stops session renewal

        var profile = await BuildProfileAsync(user, ct);
        var client = stored.ClientType == "mobile" ? AuthClient.Mobile : AuthClient.Web;
        var response = await IssueAsync(user, profile, client, ct, rotating: stored);
        return response;
    }

    public async Task LogoutAsync(string refreshToken, CancellationToken ct)
    {
        var hash = Hash(refreshToken);
        var stored = await db.RefreshTokens.SingleOrDefaultAsync(t => t.TokenHash == hash, ct);
        if (stored is { RevokedAtUtc: null })
        {
            stored.RevokedAtUtc = clock.UtcNow;
            await db.SaveChangesAsync(ct);
        }
    }

    public async Task<AuthUser> GetProfileAsync(string userId, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId) ?? throw new NotFoundException("User", userId);
        return await BuildProfileAsync(user, ct);
    }

    public async Task ChangePasswordAsync(string userId, ChangePasswordRequest request, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId) ?? throw new NotFoundException("User", userId);
        var result = await users.ChangePasswordAsync(user, request.CurrentPassword, request.NewPassword);
        if (!result.Succeeded)
            throw new RequestValidationException(new Dictionary<string, string[]>
            {
                ["newPassword"] = result.Errors.Select(e => e.Description).ToArray()
            });
    }

    // ---------------------------------------------------------------------

    private async Task<ApplicationUser> CheckPasswordAsync(string userName, string password)
    {
        var user = await users.FindByNameAsync(userName.Trim());
        if (user is null)
            throw new ForbiddenException("Invalid user name or password.");

        var result = await signIn.CheckPasswordSignInAsync(user, password, lockoutOnFailure: true);
        if (result.IsLockedOut) throw new ForbiddenException("Account is temporarily locked. Try again later.");
        if (!result.Succeeded) throw new ForbiddenException("Invalid user name or password.");
        return user;
    }

    /// <summary>
    /// MD-222/223: an employee row decides first (inactive → refused); otherwise the customer-user row (inactive user or customer → refused).
    /// MD-224: a login with neither row crashed the legacy page; it is refused with a message here.
    /// </summary>
    private async Task EnsureActiveAsync(ApplicationUser user, CancellationToken ct)
    {
        var employeeActive = await db.Employees.AsNoTracking()
            .Where(e => e.UserSecId == user.Id).Select(e => (bool?)e.IsActive).FirstOrDefaultAsync(ct);
        if (employeeActive is not null)
        {
            if (employeeActive == false) throw new ForbiddenException("This user is inactive.");
            return;
        }

        var customer = await db.CustomerUsers.AsNoTracking()
            .Where(c => c.UserSecId == user.Id).Select(c => new { c.IsActive, CustomerActive = c.Customer.IsActive })
            .FirstOrDefaultAsync(ct);
        if (customer is null)
        {
            log.LogWarning("Login refused for {UserName}: no employee or customer-user profile", user.UserName);
            throw new ForbiddenException("This account is not linked to an employee or a customer user.");
        }
        if (!customer.IsActive || !customer.CustomerActive) throw new ForbiddenException("This user is inactive.");
    }

    private async Task<AuthUser> BuildProfileAsync(ApplicationUser user, CancellationToken ct)
    {
        var roles = (await users.GetRolesAsync(user)).ToList();

        var employee = await db.Employees.AsNoTracking()
            .Where(e => e.UserSecId == user.Id && e.IsActive)
            .Select(e => new { e.EmployeeId, e.EmployeeName })
            .FirstOrDefaultAsync(ct);

        var customer = await db.CustomerUsers.AsNoTracking()
            .Where(c => c.UserSecId == user.Id && c.IsActive && c.Customer.IsActive)
            .Select(c => new { c.CustomerId, c.Customer.CustomerName })
            .FirstOrDefaultAsync(ct);

        return new AuthUser(user.Id, user.UserName!, roles,
            employee?.EmployeeId, employee?.EmployeeName,
            customer?.CustomerId, customer?.CustomerName);
    }

    private async Task<AuthResponse> IssueAsync(ApplicationUser user, AuthUser profile, AuthClient client, CancellationToken ct, RefreshToken? rotating = null)
    {
        var now = clock.UtcNow;
        var expires = now.AddMinutes(_jwt.AccessTokenMinutes);

        var claims = new List<Claim>
        {
            new(JwtRegisteredClaimNames.Sub, user.Id),
            new(JwtRegisteredClaimNames.UniqueName, user.UserName!),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString("N")),
            new(AppClaims.Client, client == AuthClient.Mobile ? "mobile" : "web"),
        };
        claims.AddRange(profile.Roles.Select(r => new Claim(ClaimTypes.Role, r)));
        if (profile.EmployeeId is { } empId) claims.Add(new Claim(AppClaims.EmployeeId, empId.ToString()));
        if (profile.CustomerId is { } custId) claims.Add(new Claim(AppClaims.CustomerId, custId.ToString()));

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwt.SigningKey));
        var token = new JwtSecurityToken(_jwt.Issuer, _jwt.Audience, claims, now, expires,
            new SigningCredentials(key, SecurityAlgorithms.HmacSha256));
        var accessToken = new JwtSecurityTokenHandler().WriteToken(token);

        var refreshPlain = Convert.ToBase64String(RandomNumberGenerator.GetBytes(48));
        var refreshHash = Hash(refreshPlain);
        var days = client == AuthClient.Mobile ? _jwt.MobileRefreshTokenDays : _jwt.WebRefreshTokenDays;

        if (rotating is not null)
        {
            rotating.RevokedAtUtc = now;
            rotating.ReplacedByHash = refreshHash;
        }

        db.RefreshTokens.Add(new RefreshToken
        {
            UserSecId = user.Id,
            TokenHash = refreshHash,
            ClientType = client == AuthClient.Mobile ? "mobile" : "web",
            CreatedAtUtc = now,
            ExpiresAtUtc = now.AddDays(days),
        });
        await db.SaveChangesAsync(ct);

        return new AuthResponse(accessToken, expires, refreshPlain, profile);
    }

    private async Task RevokeAllAsync(string userId, string clientType, CancellationToken ct)
    {
        var now = clock.UtcNow;
        await db.RefreshTokens
            .Where(t => t.UserSecId == userId && t.ClientType == clientType && t.RevokedAtUtc == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAtUtc, now), ct);
    }

    private static string Hash(string value) =>
        Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(value)));
}

public static class AppClaims
{
    public const string EmployeeId = "employee_id";
    public const string CustomerId = "customer_id";
    public const string Client = "client";
}
