using System.Security.Claims;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using KinAudits.Application.Auth;
using KinAudits.Application.Common;
using KinAudits.Domain.Identity;
using KinAudits.Infrastructure.Auth;
using KinAudits.Infrastructure.Persistence;
using KinAudits.Infrastructure.Reporting;

namespace KinAudits.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        services.AddDbContext<KinAuditsDbContext>(o => o.UseSqlServer(
            config.GetConnectionString("RetailAudit")
                ?? throw new InvalidOperationException("ConnectionStrings:RetailAudit is not configured."),
            sql => sql.CommandTimeout(config.GetValue("Database:CommandTimeoutSeconds", 120))));
        services.AddScoped<IAppDbContext>(sp => sp.GetRequiredService<KinAuditsDbContext>());

        services.Configure<JwtOptions>(config.GetSection(JwtOptions.Section));
        services.Configure<MobileOptions>(config.GetSection(MobileOptions.Section));
        services.Configure<BoldReportsOptions>(config.GetSection(BoldReportsOptions.Section));

        // Password rules mirror the legacy Identity 2 template (see docs/business-rules/02-admin-master-data.md).
        var pwd = config.GetSection("Identity:Password");
        services.AddIdentityCore<ApplicationUser>(o =>
            {
                o.Password.RequiredLength = pwd.GetValue("RequiredLength", 6);
                o.Password.RequireDigit = pwd.GetValue("RequireDigit", false);
                o.Password.RequireLowercase = pwd.GetValue("RequireLowercase", false);
                o.Password.RequireUppercase = pwd.GetValue("RequireUppercase", false);
                o.Password.RequireNonAlphanumeric = pwd.GetValue("RequireNonAlphanumeric", false);
                o.User.RequireUniqueEmail = false;
                o.User.AllowedUserNameCharacters = null!; // legacy allowed any user name
                o.Lockout.AllowedForNewUsers = true;
                o.Lockout.MaxFailedAccessAttempts = config.GetValue("Identity:Lockout:MaxFailedAttempts", 5);
                o.Lockout.DefaultLockoutTimeSpan = TimeSpan.FromMinutes(config.GetValue("Identity:Lockout:Minutes", 15));
            })
            .AddRoles<ApplicationRole>()
            .AddEntityFrameworkStores<KinAuditsDbContext>()
            .AddSignInManager()
            .AddDefaultTokenProviders();

        // Modern (V3, PBKDF2-SHA512) hashes. Legacy V2 hashes still verify and are re-hashed to V3
        // automatically on the user's next successful login.
        services.Configure<PasswordHasherOptions>(o => o.CompatibilityMode = PasswordHasherCompatibilityMode.IdentityV3);

        services.AddHttpContextAccessor();
        services.AddScoped<ICurrentUser, CurrentUser>();
        services.AddSingleton<IClock, SystemClock>();
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<KinAudits.Application.Users.IUserAdminService, Users.UserAdminService>();
        services.AddScoped<KinAudits.Application.Planning.IOutletImportService, Import.OutletImportService>();
        services.AddSingleton<Export.IPivotExcelExporter, Export.PivotExcelExporter>();
        services.AddSingleton<Export.IVisitLogExcelExporter, Export.VisitLogExcelExporter>();
        // Reporting: Bold Reports runs the legacy RDL reports in-process (no SSRS server).
        var bold = config.GetSection(BoldReportsOptions.Section).Get<BoldReportsOptions>() ?? new();
        if (!string.IsNullOrWhiteSpace(bold.LicenseKey))
            Bold.Licensing.BoldLicenseProvider.RegisterLicense(bold.LicenseKey, isOfflineValidation: bold.OfflineLicenseValidation);
        services.AddMemoryCache(); // the report viewer keeps each open report's state here
        services.AddSingleton<IReportCatalog, ReportCatalog>();
        services.AddSingleton<ReportDataSources>();
        services.AddSingleton<ChartBrowser>();
        services.AddSingleton<IReportRenderer, BoldReportRenderer>();

        return services;
    }
}

internal sealed class SystemClock : IClock
{
    public DateTime UtcNow => DateTime.UtcNow;
    public DateTime Now => DateTime.Now;
}

internal sealed class CurrentUser(IHttpContextAccessor http, KinAuditsDbContext db) : ICurrentUser
{
    private ClaimsPrincipal? Principal => http.HttpContext?.User;

    public bool IsAuthenticated => Principal?.Identity?.IsAuthenticated == true;
    public string UserId => Principal?.FindFirstValue(ClaimTypes.NameIdentifier) ?? Principal?.FindFirstValue("sub") ?? "";
    public string UserName => Principal?.Identity?.Name ?? "";
    public bool IsInRole(string role) => Principal?.IsInRole(role) == true;

    private long? _employeeId, _customerId;
    private bool _employeeLoaded, _customerLoaded;

    public async Task<long?> GetEmployeeIdAsync(CancellationToken ct = default)
    {
        if (_employeeLoaded) return _employeeId;
        _employeeLoaded = true;
        if (long.TryParse(Principal?.FindFirstValue(AppClaims.EmployeeId), out var fromClaim)) return _employeeId = fromClaim;
        if (!IsAuthenticated) return null;
        var id = UserId;
        return _employeeId = await db.Employees.Where(e => e.UserSecId == id && e.IsActive)
            .Select(e => (long?)e.EmployeeId).FirstOrDefaultAsync(ct);
    }

    public async Task<long?> GetCustomerIdAsync(CancellationToken ct = default)
    {
        if (_customerLoaded) return _customerId;
        _customerLoaded = true;
        if (long.TryParse(Principal?.FindFirstValue(AppClaims.CustomerId), out var fromClaim)) return _customerId = fromClaim;
        if (!IsAuthenticated) return null;
        var id = UserId;
        return _customerId = await db.CustomerUsers.Where(c => c.UserSecId == id && c.IsActive)
            .Select(c => (long?)c.CustomerId).FirstOrDefaultAsync(ct);
    }
}
