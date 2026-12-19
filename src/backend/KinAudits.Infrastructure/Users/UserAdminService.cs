using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.Users;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Infrastructure.Users;

/// <summary>
/// Employees (internal logins, MD-200..211) and customer users (client-portal logins, MD-190..198).
/// The login and its profile row are created, changed and deleted together in one transaction (D-13).
/// </summary>
public sealed partial class UserAdminService(
    KinAuditsDbContext db,
    UserManager<ApplicationUser> users,
    ICurrentUser current,
    IClock clock) : IUserAdminService
{
    /// <summary>AspNetRoles.Id of the Client role; never offered for employees (MD-201).</summary>
    public const string ClientRoleId = "4";

    // One user-name policy for the page and Identity (D-30). "." is kept: existing accounts use it.
    [GeneratedRegex(@"^[a-zA-Z0-9._-]{3,15}$")] private static partial Regex UserNameRx();
    // MD-190: at least 6 characters, one digit, no white space. The legacy 12-character maximum is relaxed to 64.
    [GeneratedRegex(@"^(?=.*\d)\S{6,64}$")] private static partial Regex PasswordRx();
    [GeneratedRegex(@"^\d{10,11}$")] private static partial Regex MobileRx();
    [GeneratedRegex(@"^[^@\s]+@[^@\s]+\.[^@\s]+$")] private static partial Regex EmailRx();

    // ================================================================== employees

    public async Task<IReadOnlyList<RoleOption>> EmployeeRolesAsync(CancellationToken ct) =>
        await db.Roles.AsNoTracking()
            .Where(r => r.Id != ClientRoleId)
            .OrderBy(r => r.Id)
            .Select(r => new RoleOption(r.Id, r.Name!, r.DisplayName))
            .ToListAsync(ct);

    public async Task<IReadOnlyList<EmployeeListItem>> ListEmployeesAsync(EmployeeQuery query, CancellationToken ct)
    {
        var q = db.Employees.AsNoTracking();

        // D-26: "all" really means all (legacy Search treated it as Inactive).
        q = query.Status switch
        {
            "active" => q.Where(e => e.IsActive),
            "inactive" => q.Where(e => !e.IsActive),
            _ => q,
        };

        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var s = query.Search.Trim();
            q = q.Where(e => e.EmployeeName.Contains(s) || db.Users.Any(u => u.Id == e.UserSecId && u.UserName!.Contains(s)));
        }

        // MD-209 joined roles and listed an employee once per role; here an employee appears once.
        if (!string.IsNullOrWhiteSpace(query.RoleId))
            q = q.Where(e => db.UserRoles.Any(ur => ur.UserId == e.UserSecId && ur.RoleId == query.RoleId));

        var rows = await q
            .OrderBy(e => e.EmployeeName)
            .Select(e => new
            {
                e.EmployeeId,
                e.EmployeeName,
                e.UserSecId,
                UserName = db.Users.Where(u => u.Id == e.UserSecId).Select(u => u.UserName).FirstOrDefault(),
                Roles = db.UserRoles.Where(ur => ur.UserId == e.UserSecId)
                    .Join(db.Roles, ur => ur.RoleId, r => r.Id, (ur, r) => r.Name!).ToList(),
                e.IsActive,
                Visits = e.Visits.Count,
            })
            .ToListAsync(ct);

        return rows.Select(r => new EmployeeListItem(r.EmployeeId, r.EmployeeName, r.UserName, r.Roles, r.IsActive, r.Visits,
            r.UserSecId == current.UserId)).ToList();
    }

    public async Task<EmployeeDetail> GetEmployeeAsync(long id, CancellationToken ct)
    {
        var e = await FindEmployeeAsync(id, ct, track: false);
        var userName = await db.Users.Where(u => u.Id == e.UserSecId).Select(u => u.UserName).FirstOrDefaultAsync(ct) ?? "";
        var roleIds = await db.UserRoles.Where(ur => ur.UserId == e.UserSecId).Select(ur => ur.RoleId).ToListAsync(ct);
        return new EmployeeDetail(e.EmployeeId, userName, e.EmployeeName, e.Address, NullIfEmpty(e.MobileNo1), e.MobileNo2,
            e.Email, e.JobTitle, e.HiringDate, roleIds, e.IsActive, e.Remarks);
    }

    public async Task<long> CreateEmployeeAsync(EmployeeRequest request, CancellationToken ct)
    {
        var errors = ValidateEmployee(request);
        ValidateNewLogin(request.UserName, request.Password, request.ConfirmPassword, errors);
        var roleNames = await ResolveRolesAsync(request.RoleIds, errors, ct);
        await EnsureUserNameFreeAsync(request.UserName, errors, ct);
        ThrowIfAny(errors);

        long employeeId = 0;
        await InTransactionAsync(async () =>
        {
            var user = await CreateLoginAsync(request.UserName, request.Password!, Clean(request.Email), roleNames);
            var employee = new Employee
            {
                UserSecId = user.Id,
                EmployeeName = request.Name.Trim(),
                Address = Clean(request.Address),
                MobileNo1 = Clean(request.Mobile1) ?? "", // NOT NULL column; the legacy page saved "" when empty
                MobileNo2 = Clean(request.Mobile2),
                Email = Clean(request.Email),
                JobTitle = Clean(request.JobTitle),
                HiringDate = request.HiringDate ?? DateOnly.FromDateTime(clock.Now), // MD-202: empty → today on add
                Remarks = Clean(request.Remarks),
                IsActive = true, // MD-203
            };
            db.Employees.Add(employee);
            await db.SaveChangesAsync(ct);
            employeeId = employee.EmployeeId;
        }, ct);
        return employeeId;
    }

    public async Task UpdateEmployeeAsync(long id, EmployeeRequest request, CancellationToken ct)
    {
        var employee = await FindEmployeeAsync(id, ct);
        var user = await users.FindByIdAsync(employee.UserSecId) ?? throw new NotFoundException("User", employee.UserSecId);

        var errors = ValidateEmployee(request);
        var roleNames = await ResolveRolesAsync(request.RoleIds, errors, ct);
        ThrowIfAny(errors);

        if (user.Id == current.UserId)
        {
            if (!request.IsActive) throw new BusinessRuleException("USR-SELF", "You cannot deactivate your own account.");
            if (await users.IsInRoleAsync(user, Roles.Admins) && !roleNames.Contains(Roles.Admins))
                throw new BusinessRuleException("USR-SELF", "You cannot remove the Admins role from your own account.");
        }

        await InTransactionAsync(async () =>
        {
            // The user name is read-only after creation (as MD-194 for customer users).
            employee.EmployeeName = request.Name.Trim();
            employee.Address = Clean(request.Address);
            employee.MobileNo1 = Clean(request.Mobile1) ?? "";
            employee.MobileNo2 = Clean(request.Mobile2);
            employee.Email = Clean(request.Email);
            employee.JobTitle = Clean(request.JobTitle);
            employee.HiringDate = request.HiringDate; // MD-202: empty → NULL on update
            employee.Remarks = Clean(request.Remarks);
            // MD-204 wrote supervisorId = NULL and idNo = NULL on every update; they are kept here.
            var deactivated = employee.IsActive && !request.IsActive;
            employee.IsActive = request.IsActive;

            user.Email = Clean(request.Email);
            Check(await users.UpdateAsync(user));

            // MD-205: roles are fully replaced by the checked ones.
            var currentRoles = await users.GetRolesAsync(user);
            var remove = currentRoles.Except(roleNames).ToList();
            var add = roleNames.Except(currentRoles).ToList();
            if (remove.Count > 0) Check(await users.RemoveFromRolesAsync(user, remove));
            if (add.Count > 0) Check(await users.AddToRolesAsync(user, add));

            await db.SaveChangesAsync(ct);
            if (deactivated || remove.Count > 0) await SignOutEverywhereAsync(user, ct);
        }, ct);
    }

    public async Task SetEmployeeActiveAsync(long id, bool active, CancellationToken ct)
    {
        // D-01 / MD-207: the legacy toggle flipped industries.isActive by mistake. This toggles the employee.
        var employee = await FindEmployeeAsync(id, ct);
        if (!active && employee.UserSecId == current.UserId)
            throw new BusinessRuleException("USR-SELF", "You cannot deactivate your own account.");
        if (employee.IsActive == active) return;

        employee.IsActive = active;
        await db.SaveChangesAsync(ct);
        if (!active) await SignOutEverywhereAsync(employee.UserSecId, ct);
    }

    public async Task DeleteEmployeeAsync(long id, CancellationToken ct)
    {
        var employee = await FindEmployeeAsync(id, ct);
        if (employee.UserSecId == current.UserId)
            throw new BusinessRuleException("USR-SELF", "You cannot delete your own account.");

        // D-13: the legacy page deleted the login even when the employee row could not be deleted.
        if (await db.Visits.AnyAsync(v => v.EmployeeId == id, ct))
            throw new ConflictException("This employee has visits. Deactivate the employee instead.");
        await EnsureLoginDeletableAsync(employee.UserSecId, ct);

        await InTransactionAsync(async () =>
        {
            db.Employees.Remove(employee);
            await db.SaveChangesAsync(ct);
            await DeleteLoginAsync(employee.UserSecId, ct);
        }, ct);
    }

    public async Task ResetEmployeePasswordAsync(long id, ResetPasswordRequest request, CancellationToken ct)
    {
        var employee = await FindEmployeeAsync(id, ct, track: false);
        await ResetPasswordAsync(employee.UserSecId, request, ct);
    }

    // ================================================================== customer users

    public async Task<IReadOnlyList<CustomerUserListItem>> ListCustomerUsersAsync(CustomerUserQuery query, CancellationToken ct)
    {
        // MD-197: rows without a login are hidden (inner join).
        var q = from cu in db.CustomerUsers.AsNoTracking()
                join u in db.Users on cu.UserSecId equals u.Id
                select new { cu, u.UserName, cu.Customer.CustomerName };

        q = query.Status switch
        {
            "active" => q.Where(x => x.cu.IsActive),
            "inactive" => q.Where(x => !x.cu.IsActive),
            _ => q,
        };
        if (query.CustomerId is { } customerId) q = q.Where(x => x.cu.CustomerId == customerId);
        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            // MD-197 matched customer name or full name; the user name is matched too.
            var s = query.Search.Trim();
            q = q.Where(x => x.cu.CustomerUserFullName.Contains(s) || x.CustomerName.Contains(s) || x.UserName!.Contains(s));
        }

        return await q.OrderBy(x => x.CustomerName).ThenBy(x => x.cu.CustomerUserFullName)
            .Select(x => new CustomerUserListItem(x.cu.CustomerUserId, x.cu.CustomerUserFullName, x.cu.CustomerId,
                x.CustomerName, x.UserName!, x.cu.IsActive))
            .ToListAsync(ct);
    }

    public async Task<CustomerUserDetail> GetCustomerUserAsync(long id, CancellationToken ct)
    {
        var cu = await FindCustomerUserAsync(id, ct, track: false);
        var userName = await db.Users.Where(u => u.Id == cu.UserSecId).Select(u => u.UserName).FirstOrDefaultAsync(ct) ?? "";
        return new CustomerUserDetail(cu.CustomerUserId, cu.CustomerId, userName, cu.CustomerUserFullName, cu.MobileNo1,
            cu.MobileNo2, cu.Email, cu.JobTitle, cu.IsActive, cu.Remarks);
    }

    public async Task<long> CreateCustomerUserAsync(CustomerUserRequest request, CancellationToken ct)
    {
        var errors = await ValidateCustomerUserAsync(request, ct);
        ValidateNewLogin(request.UserName, request.Password, request.ConfirmPassword, errors);
        await EnsureUserNameFreeAsync(request.UserName, errors, ct);
        ThrowIfAny(errors);

        long customerUserId = 0;
        // MD-192: login, profile row and Client role; now one transaction (the legacy steps were not).
        await InTransactionAsync(async () =>
        {
            var user = await CreateLoginAsync(request.UserName, request.Password!, request.Email.Trim(), [Roles.Client]);
            var cu = new CustomerUser
            {
                UserSecId = user.Id,
                CustomerId = request.CustomerId!.Value,
                CustomerUserFullName = request.FullName.Trim(),
                MobileNo1 = request.Mobile1.Trim(),
                MobileNo2 = Clean(request.Mobile2),
                Email = request.Email.Trim(),
                JobTitle = Clean(request.JobTitle),
                Remarks = Clean(request.Remarks),
                IsActive = true,
            };
            db.CustomerUsers.Add(cu);
            await db.SaveChangesAsync(ct);
            customerUserId = cu.CustomerUserId;
        }, ct);
        return customerUserId;
    }

    public async Task UpdateCustomerUserAsync(long id, CustomerUserRequest request, CancellationToken ct)
    {
        var cu = await FindCustomerUserAsync(id, ct);
        var errors = await ValidateCustomerUserAsync(request, ct);
        ThrowIfAny(errors);

        // MD-194: the user name is read-only; customer, name, mobiles, email, job, status and remarks are editable.
        var deactivated = cu.IsActive && !request.IsActive;
        var customerChanged = cu.CustomerId != request.CustomerId;
        cu.CustomerId = request.CustomerId!.Value;
        cu.CustomerUserFullName = request.FullName.Trim();
        cu.MobileNo1 = request.Mobile1.Trim();
        cu.MobileNo2 = Clean(request.Mobile2);
        cu.Email = request.Email.Trim();
        cu.JobTitle = Clean(request.JobTitle);
        cu.IsActive = request.IsActive;
        cu.Remarks = Clean(request.Remarks);
        await db.SaveChangesAsync(ct);

        // Moving a user to another customer changes what they may see: end their sessions.
        if (deactivated || customerChanged) await SignOutEverywhereAsync(cu.UserSecId, ct);
    }

    public async Task SetCustomerUserActiveAsync(long id, bool active, CancellationToken ct)
    {
        var cu = await FindCustomerUserAsync(id, ct);
        if (cu.IsActive == active) return;
        cu.IsActive = active;
        await db.SaveChangesAsync(ct);
        if (!active) await SignOutEverywhereAsync(cu.UserSecId, ct);
    }

    public async Task DeleteCustomerUserAsync(long id, CancellationToken ct)
    {
        // D-13 / MD-195: the legacy delete left the login behind (and it then crashed the login page, MD-224).
        var cu = await FindCustomerUserAsync(id, ct);
        await EnsureLoginDeletableAsync(cu.UserSecId, ct);
        await InTransactionAsync(async () =>
        {
            db.CustomerUsers.Remove(cu);
            await db.SaveChangesAsync(ct);
            await DeleteLoginAsync(cu.UserSecId, ct);
        }, ct);
    }

    public async Task ResetCustomerUserPasswordAsync(long id, ResetPasswordRequest request, CancellationToken ct)
    {
        var cu = await FindCustomerUserAsync(id, ct, track: false);
        await ResetPasswordAsync(cu.UserSecId, request, ct);
    }

    // ================================================================== shared

    private static Dictionary<string, List<string>> ValidateEmployee(EmployeeRequest r)
    {
        var errors = new Dictionary<string, List<string>>();
        Required(errors, "name", r.Name, 255);
        Optional(errors, "address", r.Address, 255);
        Optional(errors, "jobTitle", r.JobTitle, 255);
        Optional(errors, "remarks", r.Remarks, 255);
        // D-30: employee mobiles were not validated while customer-user mobiles were. Same format for both now.
        if (Clean(r.Mobile1) is { } m1 && !MobileRx().IsMatch(m1)) Add(errors, "mobile1", "Mobile must be 10 or 11 digits.");
        if (Clean(r.Mobile2) is { } m2 && !MobileRx().IsMatch(m2)) Add(errors, "mobile2", "Mobile must be 10 or 11 digits.");
        if (Clean(r.Email) is { } email && !EmailRx().IsMatch(email)) Add(errors, "email", "Invalid email address.");
        return errors;
    }

    private async Task<Dictionary<string, List<string>>> ValidateCustomerUserAsync(CustomerUserRequest r, CancellationToken ct)
    {
        var errors = new Dictionary<string, List<string>>();
        Required(errors, "fullName", r.FullName, 255);
        Required(errors, "mobile1", r.Mobile1, 11);
        Required(errors, "email", r.Email, 255);
        Optional(errors, "jobTitle", r.JobTitle, 255);
        Optional(errors, "remarks", r.Remarks, 255);
        if (Clean(r.Mobile1) is { } m1 && !MobileRx().IsMatch(m1)) Add(errors, "mobile1", "Mobile must be 10 or 11 digits.");
        if (Clean(r.Mobile2) is { } m2 && !MobileRx().IsMatch(m2)) Add(errors, "mobile2", "Mobile must be 10 or 11 digits.");
        if (Clean(r.Email) is { } email && !EmailRx().IsMatch(email)) Add(errors, "email", "Invalid email address.");
        if (r.CustomerId is null || !await db.Customers.AnyAsync(c => c.CustomerId == r.CustomerId, ct)) Add(errors, "customerId", "Choose a customer.");
        return errors;
    }

    private static void ValidateNewLogin(string? userName, string? password, string? confirm, Dictionary<string, List<string>> errors)
    {
        if (string.IsNullOrWhiteSpace(userName) || !UserNameRx().IsMatch(userName.Trim()))
            Add(errors, "userName", "3–15 characters: letters, digits, '.', '_' or '-'.");
        ValidatePassword(password, confirm, errors);
    }

    private static void ValidatePassword(string? password, string? confirm, Dictionary<string, List<string>> errors)
    {
        if (string.IsNullOrEmpty(password) || !PasswordRx().IsMatch(password))
            Add(errors, "password", "At least 6 characters with at least one digit and no spaces.");
        else if (password != confirm)
            Add(errors, "confirmPassword", "The passwords do not match.");
    }

    private async Task EnsureUserNameFreeAsync(string? userName, Dictionary<string, List<string>> errors, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(userName)) return;
        // MD-191 / MD-200: "اسم المستخدم موجود بالفعل برجاء اختيار اسم آخر"
        if (await users.FindByNameAsync(userName.Trim()) is not null)
            Add(errors, "userName", "This user name already exists. Please choose another one.");
    }

    private async Task<List<string>> ResolveRolesAsync(IReadOnlyList<string>? roleIds, Dictionary<string, List<string>> errors, CancellationToken ct)
    {
        var ids = (roleIds ?? []).Distinct().ToList();
        if (ids.Contains(ClientRoleId)) Add(errors, "roleIds", "The Client role is for customer users only.");
        var names = await db.Roles.Where(r => ids.Contains(r.Id) && r.Id != ClientRoleId).Select(r => r.Name!).ToListAsync(ct);
        if (names.Count != ids.Count(i => i != ClientRoleId)) Add(errors, "roleIds", "Unknown role.");
        return names; // MD-201: zero roles is allowed
    }

    private async Task<ApplicationUser> CreateLoginAsync(string userName, string password, string? email, IReadOnlyCollection<string> roleNames)
    {
        var user = new ApplicationUser { UserName = userName.Trim(), Email = email, EmailConfirmed = email is not null };
        Check(await users.CreateAsync(user, password));
        if (roleNames.Count > 0) Check(await users.AddToRolesAsync(user, roleNames));
        return user;
    }

    private async Task EnsureLoginDeletableAsync(string userId, CancellationToken ct)
    {
        // outlets.creatorUserId / tempOutlets.creatorUserId reference the login without cascade.
        if (await db.Outlets.AnyAsync(o => o.CreatorUserId == userId, ct) || await db.TempOutlets.AnyAsync(o => o.CreatorUserId == userId, ct))
            throw new ConflictException("This user created outlets. Deactivate the user instead.");
    }

    private async Task DeleteLoginAsync(string userId, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId);
        if (user is null) return;
        // Roles, claims, tokens, dealsUsers and refreshTokens cascade in the database.
        Check(await users.DeleteAsync(user));
    }

    private async Task ResetPasswordAsync(string userId, ResetPasswordRequest request, CancellationToken ct)
    {
        var errors = new Dictionary<string, List<string>>();
        ValidatePassword(request.Password, request.ConfirmPassword, errors);
        ThrowIfAny(errors);

        var user = await users.FindByIdAsync(userId) ?? throw new NotFoundException("User", userId);
        // MD-196 used RemovePassword + AddPassword; the reset token flow does the same and also rotates the security stamp.
        var token = await users.GeneratePasswordResetTokenAsync(user);
        Check(await users.ResetPasswordAsync(user, token, request.Password));
        await users.SetLockoutEndDateAsync(user, null);
        await users.ResetAccessFailedCountAsync(user);
        await SignOutEverywhereAsync(user, ct);
    }

    private Task SignOutEverywhereAsync(ApplicationUser user, CancellationToken ct) => SignOutEverywhereAsync(user.Id, ct);

    /// <summary>D-14: revoke refresh tokens so a deactivated user cannot renew; the access token expires within minutes.</summary>
    private async Task SignOutEverywhereAsync(string userId, CancellationToken ct)
    {
        var now = clock.UtcNow;
        await db.RefreshTokens.Where(t => t.UserSecId == userId && t.RevokedAtUtc == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAtUtc, now), ct);
    }

    private async Task<Employee> FindEmployeeAsync(long id, CancellationToken ct, bool track = true)
    {
        var q = track ? db.Employees : db.Employees.AsNoTracking();
        return await q.FirstOrDefaultAsync(e => e.EmployeeId == id, ct) ?? throw new NotFoundException("Employee", id);
    }

    private async Task<CustomerUser> FindCustomerUserAsync(long id, CancellationToken ct, bool track = true)
    {
        var q = track ? db.CustomerUsers : db.CustomerUsers.AsNoTracking();
        return await q.FirstOrDefaultAsync(c => c.CustomerUserId == id, ct) ?? throw new NotFoundException("Customer user", id);
    }

    private async Task InTransactionAsync(Func<Task> work, CancellationToken ct)
    {
        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await db.Database.BeginTransactionAsync(ct);
            await work();
            await tx.CommitAsync(ct);
        });
    }

    private static void Check(IdentityResult result)
    {
        if (result.Succeeded) return;
        var errors = new Dictionary<string, List<string>>();
        foreach (var e in result.Errors)
        {
            var field = e.Code.StartsWith("Password", StringComparison.Ordinal) ? "password"
                : e.Code.Contains("UserName", StringComparison.Ordinal) ? "userName" : "";
            Add(errors, field, e.Description);
        }
        ThrowIfAny(errors);
    }

    private static void Required(Dictionary<string, List<string>> errors, string field, string? value, int max)
    {
        if (string.IsNullOrWhiteSpace(value)) Add(errors, field, "Required.");
        else Optional(errors, field, value, max);
    }

    private static void Optional(Dictionary<string, List<string>> errors, string field, string? value, int max)
    {
        if (value is not null && value.Trim().Length > max) Add(errors, field, $"At most {max} characters.");
    }

    private static void Add(Dictionary<string, List<string>> errors, string field, string message)
    {
        if (!errors.TryGetValue(field, out var list)) errors[field] = list = [];
        list.Add(message);
    }

    private static void ThrowIfAny(Dictionary<string, List<string>> errors)
    {
        if (errors.Count > 0) throw new RequestValidationException(errors.ToDictionary(e => e.Key, e => e.Value.ToArray()));
    }

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
    private static string? NullIfEmpty(string? value) => string.IsNullOrEmpty(value) ? null : value;
}
