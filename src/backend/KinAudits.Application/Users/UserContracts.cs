namespace KinAudits.Application.Users;

/// <summary>A role an employee can hold. The Client role (id "4") is never offered for employees (MD-201).</summary>
public record RoleOption(string Id, string Name, string? DisplayName);

public record EmployeeQuery(string? Search = null, string? RoleId = null, string Status = "all");

public record EmployeeListItem(long EmployeeId, string Name, string? UserName, IReadOnlyList<string> Roles, bool IsActive, int Visits, bool IsSelf);

public record EmployeeDetail(
    long EmployeeId, string UserName, string Name, string? Address, string? Mobile1, string? Mobile2,
    string? Email, string? JobTitle, DateOnly? HiringDate, IReadOnlyList<string> RoleIds, bool IsActive, string? Remarks);

/// <summary>Password and confirmation are required on create and ignored on update (use reset-password).</summary>
public record EmployeeRequest(
    string UserName, string? Password, string? ConfirmPassword, string Name, string? Address,
    string? Mobile1, string? Mobile2, string? Email, string? JobTitle, DateOnly? HiringDate,
    IReadOnlyList<string>? RoleIds, string? Remarks, bool IsActive = true);

public record CustomerUserQuery(string? Search = null, long? CustomerId = null, string Status = "all");

public record CustomerUserListItem(long CustomerUserId, string FullName, long CustomerId, string CustomerName, string UserName, bool IsActive);

public record CustomerUserDetail(
    long CustomerUserId, long CustomerId, string UserName, string FullName, string Mobile1, string? Mobile2,
    string Email, string? JobTitle, bool IsActive, string? Remarks);

public record CustomerUserRequest(
    long? CustomerId, string UserName, string? Password, string? ConfirmPassword, string FullName,
    string Mobile1, string? Mobile2, string Email, string? JobTitle, string? Remarks, bool IsActive = true);

public record ResetPasswordRequest(string Password, string ConfirmPassword);

/// <summary>Back-office management of internal logins (employees) and client-portal logins (customer users).</summary>
public interface IUserAdminService
{
    Task<IReadOnlyList<RoleOption>> EmployeeRolesAsync(CancellationToken ct);
    Task<IReadOnlyList<EmployeeListItem>> ListEmployeesAsync(EmployeeQuery query, CancellationToken ct);
    Task<EmployeeDetail> GetEmployeeAsync(long id, CancellationToken ct);
    Task<long> CreateEmployeeAsync(EmployeeRequest request, CancellationToken ct);
    Task UpdateEmployeeAsync(long id, EmployeeRequest request, CancellationToken ct);
    Task SetEmployeeActiveAsync(long id, bool active, CancellationToken ct);
    Task DeleteEmployeeAsync(long id, CancellationToken ct);
    Task ResetEmployeePasswordAsync(long id, ResetPasswordRequest request, CancellationToken ct);

    Task<IReadOnlyList<CustomerUserListItem>> ListCustomerUsersAsync(CustomerUserQuery query, CancellationToken ct);
    Task<CustomerUserDetail> GetCustomerUserAsync(long id, CancellationToken ct);
    Task<long> CreateCustomerUserAsync(CustomerUserRequest request, CancellationToken ct);
    Task UpdateCustomerUserAsync(long id, CustomerUserRequest request, CancellationToken ct);
    Task SetCustomerUserActiveAsync(long id, bool active, CancellationToken ct);
    Task DeleteCustomerUserAsync(long id, CancellationToken ct);
    Task ResetCustomerUserPasswordAsync(long id, ResetPasswordRequest request, CancellationToken ct);
}
