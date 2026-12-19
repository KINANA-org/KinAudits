using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using KinAudits.Application.Auth;
using KinAudits.Application.Common;
using KinAudits.Application.Users;
using KinAudits.Infrastructure;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Tests;

/// <summary>Employees and customer users against the restored legacy sandbox, through the real Identity stack. Cleans up after itself.</summary>
public sealed class UsersIntegrationTests
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private const string EmpUser = "zz.test.emp";
    private const string CustUser = "zz.test.cu";

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    private sealed class FakeCurrentUser(string userId) : ICurrentUser
    {
        public bool IsAuthenticated => true;
        public string UserId => userId;
        public string UserName => "test";
        public bool IsInRole(string role) => role == "Admins";
        public Task<long?> GetEmployeeIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
        public Task<long?> GetCustomerIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
    }

    private static ServiceProvider BuildServices(string currentUserId = "not-a-user")
    {
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?>
        {
            ["ConnectionStrings:RetailAudit"] = Cs,
            ["Jwt:SigningKey"] = "integration-test-signing-key-0123456789abcdef",
            ["Identity:Password:RequireDigit"] = "true",
        }).Build();
        var services = new ServiceCollection();
        services.AddLogging();
        services.AddAuthentication();
        services.AddInfrastructure(config);
        services.AddScoped<ICurrentUser>(_ => new FakeCurrentUser(currentUserId));
        return services.BuildServiceProvider();
    }

    private static async Task<T> InScopeAsync<T>(ServiceProvider sp, Func<IServiceProvider, Task<T>> work)
    {
        await using var scope = sp.CreateAsyncScope();
        return await work(scope.ServiceProvider);
    }

    private static Task InScopeAsync(ServiceProvider sp, Func<IServiceProvider, Task> work) =>
        InScopeAsync(sp, async s => { await work(s); return 0; });

    private static Task<AuthResponse> WebLogin(ServiceProvider sp, string user, string password) =>
        InScopeAsync(sp, s => s.GetRequiredService<IAuthService>().LoginWebAsync(new LoginRequest(user, password), default));

    private static Task<AuthResponse> MobileLogin(ServiceProvider sp, string user, string password) =>
        InScopeAsync(sp, s => s.GetRequiredService<IAuthService>().LoginMobileAsync(new MobileLoginRequest(user, password, "4"), default));

    [Fact]
    public async Task Employee_and_customer_user_lifecycle_apply_the_rules()
    {
        if (!await CanConnectAsync()) return;
        await CleanupAsync();
        var ct = CancellationToken.None;
        await using var sp = BuildServices();
        IUserAdminService Svc(IServiceProvider s) => s.GetRequiredService<IUserAdminService>();

        try
        {
            // ---------------- employee: validation
            var bad = new EmployeeRequest(EmpUser, "short", "short", "", null, "123", null, "x", null, null, ["4"], null);
            var v = await Assert.ThrowsAsync<RequestValidationException>(() => InScopeAsync(sp, s => Svc(s).CreateEmployeeAsync(bad, ct)));
            Assert.Contains("password", v.Errors.Keys);
            Assert.Contains("name", v.Errors.Keys);
            Assert.Contains("mobile1", v.Errors.Keys);   // D-30: employee mobiles are validated now
            Assert.Contains("email", v.Errors.Keys);
            Assert.Contains("roleIds", v.Errors.Keys);   // MD-201: never the Client role

            var dup = new EmployeeRequest("Ahmedmohamed", "pass123", "pass123", "Dup", null, null, null, null, null, null, ["2"], null);
            v = await Assert.ThrowsAsync<RequestValidationException>(() => InScopeAsync(sp, s => Svc(s).CreateEmployeeAsync(dup, ct)));
            Assert.Contains("userName", v.Errors.Keys); // MD-200: user name already exists

            // ---------------- employee: create as surveyor
            var create = new EmployeeRequest(EmpUser, "pass123", "pass123", "مستطلع اختبار", null, "01012345678", null, null, null, null, ["2"], null);
            var empId = await InScopeAsync(sp, s => Svc(s).CreateEmployeeAsync(create, ct));
            var detail = await InScopeAsync(sp, s => Svc(s).GetEmployeeAsync(empId, ct));
            Assert.Equal(["2"], detail.RoleIds);
            Assert.Equal(DateOnly.FromDateTime(DateTime.Now), detail.HiringDate); // MD-202: empty → today

            var mobile = await MobileLogin(sp, EmpUser, "pass123");
            Assert.Equal(empId, mobile.User.EmployeeId);
            await Assert.ThrowsAsync<ForbiddenException>(() => WebLogin(sp, EmpUser, "pass123")); // surveyors have no web UI

            // ---------------- update: roles fully replaced (MD-205), supervisor kept (not MD-204)
            await using (var cn = new SqlConnection(Cs))
            {
                await cn.OpenAsync();
                await new SqlCommand($"UPDATE employees SET idNo = N'ID-1' WHERE employeeId = {empId}", cn).ExecuteNonQueryAsync();
            }
            var update = create with { Name = "مشغل اختبار", RoleIds = ["3"], HiringDate = null };
            await InScopeAsync(sp, s => Svc(s).UpdateEmployeeAsync(empId, update, ct));
            detail = await InScopeAsync(sp, s => Svc(s).GetEmployeeAsync(empId, ct));
            Assert.Equal(["3"], detail.RoleIds);
            Assert.Null(detail.HiringDate); // MD-202: empty → NULL on update
            Assert.Equal("ID-1", await ScalarAsync<string>($"SELECT idNo FROM employees WHERE employeeId = {empId}"));
            // removing a role ended the mobile session
            await Assert.ThrowsAsync<ForbiddenException>(() =>
                InScopeAsync(sp, s => s.GetRequiredService<IAuthService>().RefreshAsync(mobile.RefreshToken, ct)));

            var web = await WebLogin(sp, EmpUser, "pass123"); // Operator → back office

            // ---------------- list filters (D-26: "all" is all; MD-209: one row per employee)
            var list = await InScopeAsync(sp, s => Svc(s).ListEmployeesAsync(new EmployeeQuery(EmpUser, null, "all"), ct));
            Assert.Single(list);
            Assert.Empty(await InScopeAsync(sp, s => Svc(s).ListEmployeesAsync(new EmployeeQuery(EmpUser, "2", "all"), ct)));
            var all = await InScopeAsync(sp, s => Svc(s).ListEmployeesAsync(new EmployeeQuery(), ct));
            Assert.Equal(all.Count, all.Select(e => e.EmployeeId).Distinct().Count());
            Assert.Equal(await ScalarAsync<int>("SELECT COUNT(*) FROM employees"), all.Count);

            // ---------------- deactivate (D-01: the employee, not an industry) and D-14
            var industriesBefore = await ScalarAsync<int>("SELECT COUNT(*) FROM industries WHERE isActive = 1");
            await InScopeAsync(sp, s => Svc(s).SetEmployeeActiveAsync(empId, false, ct));
            Assert.Equal(industriesBefore, await ScalarAsync<int>("SELECT COUNT(*) FROM industries WHERE isActive = 1"));
            var inactive = await Assert.ThrowsAsync<ForbiddenException>(() => WebLogin(sp, EmpUser, "pass123"));
            Assert.Contains("inactive", inactive.Message);
            await Assert.ThrowsAsync<ForbiddenException>(() =>
                InScopeAsync(sp, s => s.GetRequiredService<IAuthService>().RefreshAsync(web.RefreshToken, ct)));
            await InScopeAsync(sp, s => Svc(s).SetEmployeeActiveAsync(empId, true, ct));

            // ---------------- reset password (MD-210)
            await InScopeAsync(sp, s => Svc(s).ResetEmployeePasswordAsync(empId, new ResetPasswordRequest("newpass9", "newpass9"), ct));
            await Assert.ThrowsAsync<ForbiddenException>(() => WebLogin(sp, EmpUser, "pass123"));
            await WebLogin(sp, EmpUser, "newpass9");

            // ---------------- self-protection
            var empUserId = await ScalarAsync<string>($"SELECT userSecId FROM employees WHERE employeeId = {empId}");
            await using (var selfSp = BuildServices(empUserId))
            {
                await Assert.ThrowsAsync<BusinessRuleException>(() => InScopeAsync(selfSp, s => Svc(s).SetEmployeeActiveAsync(empId, false, ct)));
                await Assert.ThrowsAsync<BusinessRuleException>(() => InScopeAsync(selfSp, s => Svc(s).DeleteEmployeeAsync(empId, ct)));
            }

            // ---------------- an employee with visits cannot be deleted (D-13)
            await Assert.ThrowsAsync<ConflictException>(() => InScopeAsync(sp, s => Svc(s).DeleteEmployeeAsync(6, ct)));

            // ---------------- delete removes the employee and the login together
            await InScopeAsync(sp, s => Svc(s).DeleteEmployeeAsync(empId, ct));
            Assert.Equal(0, await ScalarAsync<int>($"SELECT COUNT(*) FROM AspNetUsers WHERE UserName = N'{EmpUser}'"));

            // ---------------- customer user (MD-190..196)
            var customerId = await ScalarAsync<long>("SELECT TOP 1 customerId FROM customers WHERE isActive = 1 ORDER BY customerId");
            var badCu = new CustomerUserRequest(customerId, CustUser, "pass123", "pass124", "عميل اختبار", "", null, "", null, null);
            v = await Assert.ThrowsAsync<RequestValidationException>(() => InScopeAsync(sp, s => Svc(s).CreateCustomerUserAsync(badCu, ct)));
            Assert.Contains("confirmPassword", v.Errors.Keys);
            Assert.Contains("mobile1", v.Errors.Keys);
            Assert.Contains("email", v.Errors.Keys);

            var cu = badCu with { ConfirmPassword = "pass123", Mobile1 = "0501234567", Email = "zz@test.local" };
            var cuId = await InScopeAsync(sp, s => Svc(s).CreateCustomerUserAsync(cu, ct));
            var client = await WebLogin(sp, CustUser, "pass123");
            Assert.Contains("Client", client.User.Roles);
            Assert.Equal(customerId, client.User.CustomerId);

            var cuList = await InScopeAsync(sp, s => Svc(s).ListCustomerUsersAsync(new CustomerUserQuery(CustUser), ct));
            Assert.Single(cuList);

            await InScopeAsync(sp, s => Svc(s).SetCustomerUserActiveAsync(cuId, false, ct));
            await Assert.ThrowsAsync<ForbiddenException>(() => WebLogin(sp, CustUser, "pass123"));
            await Assert.ThrowsAsync<ForbiddenException>(() =>
                InScopeAsync(sp, s => s.GetRequiredService<IAuthService>().RefreshAsync(client.RefreshToken, ct)));

            // D-13 / MD-195: deleting the customer user also deletes its login (no orphan that crashes login)
            await InScopeAsync(sp, s => Svc(s).DeleteCustomerUserAsync(cuId, ct));
            Assert.Equal(0, await ScalarAsync<int>($"SELECT COUNT(*) FROM AspNetUsers WHERE UserName = N'{CustUser}'"));
        }
        finally
        {
            await CleanupAsync();
        }
    }

    private static async Task<T> ScalarAsync<T>(string sql)
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        return (T)Convert.ChangeType((await new SqlCommand(sql, cn).ExecuteScalarAsync())!, typeof(T));
    }

    private static async Task CleanupAsync()
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        await new SqlCommand($"""
            DECLARE @ids TABLE (Id nvarchar(128));
            INSERT @ids SELECT Id FROM AspNetUsers WHERE UserName IN (N'{EmpUser}', N'{CustUser}');
            DELETE FROM employees WHERE userSecId IN (SELECT Id FROM @ids);
            DELETE FROM customerUsers WHERE userSecId IN (SELECT Id FROM @ids);
            DELETE FROM AspNetUsers WHERE Id IN (SELECT Id FROM @ids);
            """, cn).ExecuteNonQueryAsync();
    }
}
