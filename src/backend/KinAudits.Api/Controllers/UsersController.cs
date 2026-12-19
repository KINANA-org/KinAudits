using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Users;

namespace KinAudits.Api.Controllers;

/// <summary>
/// Employees (internal logins). Admins only: the legacy /Admin folder also let Operators in,
/// which allowed an Operator to create an Admin account.
/// </summary>
[ApiController]
[Route("api/users/employees")]
[Authorize(Policy = Policies.AdminOnly)]
public sealed class EmployeesController(IUserAdminService service) : ControllerBase
{
    [HttpGet("roles")]
    public Task<IReadOnlyList<RoleOption>> Roles(CancellationToken ct) => service.EmployeeRolesAsync(ct);

    [HttpGet]
    public Task<IReadOnlyList<EmployeeListItem>> List([FromQuery] EmployeeQuery query, CancellationToken ct) => service.ListEmployeesAsync(query, ct);

    [HttpGet("{id:long}")]
    public Task<EmployeeDetail> Get(long id, CancellationToken ct) => service.GetEmployeeAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(EmployeeRequest request, CancellationToken ct) => new { employeeId = await service.CreateEmployeeAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, EmployeeRequest request, CancellationToken ct) { await service.UpdateEmployeeAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await service.SetEmployeeActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await service.DeleteEmployeeAsync(id, ct); return NoContent(); }

    [HttpPost("{id:long}/reset-password")]
    public async Task<IActionResult> ResetPassword(long id, ResetPasswordRequest request, CancellationToken ct) { await service.ResetEmployeePasswordAsync(id, request, ct); return NoContent(); }
}

/// <summary>Customer users (client-portal logins).</summary>
[ApiController]
[Route("api/users/customer-users")]
[Authorize(Policy = Policies.AdminOnly)]
public sealed class CustomerUsersController(IUserAdminService service) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<CustomerUserListItem>> List([FromQuery] CustomerUserQuery query, CancellationToken ct) => service.ListCustomerUsersAsync(query, ct);

    [HttpGet("{id:long}")]
    public Task<CustomerUserDetail> Get(long id, CancellationToken ct) => service.GetCustomerUserAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(CustomerUserRequest request, CancellationToken ct) => new { customerUserId = await service.CreateCustomerUserAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, CustomerUserRequest request, CancellationToken ct) { await service.UpdateCustomerUserAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await service.SetCustomerUserActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await service.DeleteCustomerUserAsync(id, ct); return NoContent(); }

    [HttpPost("{id:long}/reset-password")]
    public async Task<IActionResult> ResetPassword(long id, ResetPasswordRequest request, CancellationToken ct) { await service.ResetCustomerUserPasswordAsync(id, request, ct); return NoContent(); }
}
