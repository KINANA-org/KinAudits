using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.ClientPortal;
using KinAudits.Infrastructure.Export;

namespace KinAudits.Api.Controllers;

/// <summary>Client portal (legacy ClientSite/*): Admins and Client users only (RPT-001). Every call is scoped on the server.</summary>
[ApiController]
[Route("api/client")]
[Authorize(Policy = Policies.ClientPortal)]
public sealed class ClientPortalController(IClientPortalService portal, IPivotExcelExporter excel) : ControllerBase
{
    [HttpGet("context")]
    public Task<PortalContext> Context(CancellationToken ct) => portal.ContextAsync(ct);

    [HttpGet("dashboard/options")]
    public Task<DashboardOptions> Options(CancellationToken ct) => portal.DashboardOptionsAsync(ct);

    [HttpPost("dashboard/pivot")]
    public Task<PivotResult> Pivot(PivotRequest request, CancellationToken ct) => portal.PivotAsync(request, ct);

    /// <summary>Excel export of the same pivot (RPT-038); the title lines describe the filters.</summary>
    [HttpPost("dashboard/export")]
    public async Task<IActionResult> Export(PivotExportRequest request, CancellationToken ct)
    {
        var pivot = await portal.PivotAsync(request.Pivot, ct);
        var bytes = excel.Export(pivot, request.Title ?? [], request.Arabic);
        return File(bytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "dashboard.xlsx");
    }

    [HttpGet("deals")]
    public Task<IReadOnlyList<NamedOption>> Deals(CancellationToken ct) => portal.DealsAsync(ct);

    [HttpGet("executions")]
    public Task<IReadOnlyList<ExecutionCard>> Executions([FromQuery] long? dealId, CancellationToken ct) => portal.ExecutionsAsync(dealId, ct);

    [HttpGet("executions/{id:long}")]
    public Task<ExecutionOverview> Execution(long id, CancellationToken ct) => portal.ExecutionAsync(id, ct);
}

public record PivotExportRequest(PivotRequest Pivot, IReadOnlyList<string>? Title, bool Arabic = false);
