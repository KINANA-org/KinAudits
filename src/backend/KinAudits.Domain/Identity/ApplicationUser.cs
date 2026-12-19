using Microsoft.AspNetCore.Identity;

namespace KinAudits.Domain.Identity;

/// <summary>
/// Maps onto the legacy ASP.NET Identity 2.x <c>AspNetUsers</c> table.
/// Business profile data lives in <c>employees</c> (surveyors/admins) or
/// <c>customerUsers</c> (client portal users), linked through <c>userSecId</c>.
/// </summary>
public class ApplicationUser : IdentityUser
{
}

/// <summary>Maps onto the legacy <c>AspNetRoles</c> table (which carries displayName/isActive).</summary>
public class ApplicationRole : IdentityRole
{
    public string? DisplayName { get; set; }
    public bool IsActive { get; set; } = true;
}

/// <summary>Role names exactly as stored in the legacy database.</summary>
public static class Roles
{
    public const string Admins = "Admins";
    public const string Surveyors = "Surveyors";
    public const string Operator = "Operator";
    public const string Client = "Client";

    public const string BackOffice = Admins + "," + Operator;
}
