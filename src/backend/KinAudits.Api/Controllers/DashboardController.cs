using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Dashboard;

namespace KinAudits.Api.Controllers;

[ApiController]
[Route("api/dashboard")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class DashboardController(IDashboardService dashboard) : ControllerBase
{
    [HttpGet]
    public Task<DashboardResponse> Get([FromQuery] long? scheduleId, CancellationToken ct) => dashboard.GetAsync(scheduleId, ct);
}
