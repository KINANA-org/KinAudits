using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Common;
using KinAudits.Application.Planning;

namespace KinAudits.Api.Controllers;

/// <summary>Campaign wizard: header, scope, report sets, periods, export formats.</summary>
[ApiController]
[Route("api/planning/campaigns")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class CampaignsController(ICampaignService campaigns) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<CampaignListItem>> List([FromQuery] long? dealId, [FromQuery] string? search, [FromQuery] string status = "all", CancellationToken ct = default)
        => campaigns.ListAsync(dealId, search, status, ct);

    [HttpGet("{id:long}")]
    public Task<CampaignDetail> Get(long id, CancellationToken ct) => campaigns.GetAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(CampaignHeaderRequest request, CancellationToken ct) => new { campaignId = await campaigns.CreateAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, CampaignHeaderRequest request, CancellationToken ct) { await campaigns.UpdateAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await campaigns.SetActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await campaigns.DeleteAsync(id, ct); return NoContent(); }

    [HttpGet("scope-options")]
    public Task<ScopeOptions> ScopeOptions(CancellationToken ct) => campaigns.ScopeOptionsAsync(ct);

    [HttpPut("{id:long}/scope")]
    public Task<ScopeSaveResult> SaveScope(long id, CampaignScope scope, CancellationToken ct) => campaigns.SaveScopeAsync(id, scope, ct);

    [HttpGet("report-set-options")]
    public Task<ReportSetOptions> ReportSetOptions([FromQuery] long surveyId, CancellationToken ct) => campaigns.ReportSetOptionsAsync(surveyId, ct);

    [HttpPost("{id:long}/report-sets")]
    public Task<ReportSetSaveResult> AddReportSet(long id, ReportSetRequest request, CancellationToken ct) => campaigns.SaveReportSetAsync(id, null, request, ct);

    [HttpPut("{id:long}/report-sets/{reportSetId:long}")]
    public Task<ReportSetSaveResult> UpdateReportSet(long id, long reportSetId, ReportSetRequest request, CancellationToken ct) => campaigns.SaveReportSetAsync(id, reportSetId, request, ct);

    [HttpDelete("{id:long}/report-sets/{reportSetId:long}")]
    public async Task<IActionResult> DeleteReportSet(long id, long reportSetId, CancellationToken ct) { await campaigns.DeleteReportSetAsync(id, reportSetId, ct); return NoContent(); }

    [HttpPost("{id:long}/periods")]
    public async Task<object> AddPeriod(long id, PeriodRequest request, CancellationToken ct) => new { periodId = await campaigns.SavePeriodAsync(id, null, request, ct) };

    [HttpPut("{id:long}/periods/{periodId:long}")]
    public async Task<IActionResult> UpdatePeriod(long id, long periodId, PeriodRequest request, CancellationToken ct) { await campaigns.SavePeriodAsync(id, periodId, request, ct); return NoContent(); }

    [HttpDelete("{id:long}/periods/{periodId:long}")]
    public async Task<IActionResult> DeletePeriod(long id, long periodId, CancellationToken ct) { await campaigns.DeletePeriodAsync(id, periodId, ct); return NoContent(); }

    [HttpPost("{id:long}/configure")]
    public async Task<IActionResult> Configure(long id, ConfigureRequest request, CancellationToken ct) { await campaigns.ConfigureAsync(id, request, ct); return NoContent(); }
}

/// <summary>Visit planning (assignment) and visit review.</summary>
[ApiController]
[Route("api/planning/visits")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class VisitsController(IVisitPlanningService visits) : ControllerBase
{
    [HttpGet("surveyors")]
    public Task<IReadOnlyList<LookupItem>> Surveyors(CancellationToken ct) => visits.SurveyorsAsync(ct);

    [HttpGet("campaign-options")]
    public Task<IReadOnlyList<LookupItem>> CampaignOptions([FromQuery] long? dealId, CancellationToken ct) => visits.CampaignOptionsAsync(dealId, ct);

    [HttpGet("plan")]
    public Task<SurveyorPlan> Plan([FromQuery] long employeeId, [FromQuery] int year, [FromQuery] int month, CancellationToken ct)
        => visits.GetPlanAsync(employeeId, new MonthRef(year, month), ct);

    [HttpGet("outlets")]
    public Task<IReadOnlyList<OutletDistrict>> Outlets([FromQuery] OutletSearch search, CancellationToken ct) => visits.SearchOutletsAsync(search, ct);

    [HttpPost("assign")]
    public Task<BulkResult> Assign(AssignRequest request, CancellationToken ct) => visits.AssignAsync(request, ct);

    [HttpPost("remove")]
    public Task<BulkResult> Remove(VisitIdsRequest request, CancellationToken ct) => visits.RemoveAsync(request, ct);

    [HttpPost("reassign")]
    public Task<BulkResult> Reassign(ReassignRequest request, CancellationToken ct) => visits.ReassignAsync(request, ct);

    [HttpPost("copy")]
    public Task<BulkResult> Copy(CopyRequest request, CancellationToken ct) => visits.CopyAsync(request, ct);

    [HttpPost("campaigns/add")]
    public Task<BulkResult> AddCampaign(VisitCampaignRequest request, CancellationToken ct) => visits.AddCampaignAsync(request, ct);

    [HttpPost("campaigns/remove")]
    public Task<BulkResult> RemoveCampaign(VisitCampaignRequest request, CancellationToken ct) => visits.RemoveCampaignAsync(request, ct);

    [HttpGet("review")]
    public Task<PagedResult<VisitReviewRow>> Review([FromQuery] VisitReviewQuery query, CancellationToken ct) => visits.ReviewAsync(query, ct);

    [HttpGet("{visitId:long}")]
    public Task<VisitDetailView> Get(long visitId, CancellationToken ct) => visits.GetVisitAsync(visitId, ct);
}
