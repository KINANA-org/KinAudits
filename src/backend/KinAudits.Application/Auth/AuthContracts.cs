namespace KinAudits.Application.Auth;

public record LoginRequest(string UserName, string Password);

/// <summary>Mobile login also carries the app version (legacy header MOBILE_APP-VERSION).</summary>
public record MobileLoginRequest(string UserName, string Password, string AppVersion);

public record RefreshRequest(string RefreshToken);

public record ChangePasswordRequest(string CurrentPassword, string NewPassword);

public record AuthUser(
    string UserId,
    string UserName,
    IReadOnlyList<string> Roles,
    long? EmployeeId,
    string? EmployeeName,
    long? CustomerId,
    string? CustomerName);

public record AuthResponse(string AccessToken, DateTime AccessTokenExpiresAtUtc, string RefreshToken, AuthUser User);

public enum AuthClient { Web, Mobile }

public interface IAuthService
{
    Task<AuthResponse> LoginWebAsync(LoginRequest request, CancellationToken ct);
    Task<AuthResponse> LoginMobileAsync(MobileLoginRequest request, CancellationToken ct);
    Task<AuthResponse> RefreshAsync(string refreshToken, CancellationToken ct);
    Task LogoutAsync(string refreshToken, CancellationToken ct);
    Task<AuthUser> GetProfileAsync(string userId, CancellationToken ct);
    Task ChangePasswordAsync(string userId, ChangePasswordRequest request, CancellationToken ct);
}
