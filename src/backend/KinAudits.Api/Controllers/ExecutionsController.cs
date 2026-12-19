using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Common;
using KinAudits.Application.Planning;

namespace KinAudits.Api.Controllers;

/// <summary>Execution definitions (Admin/Execution/*). Running an execution is not ported yet.</summary>
[ApiController]
[Route("api/planning/executions")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class ExecutionsController(IExecutionService executions) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<ExecutionListItem>> Search([FromQuery] ExecutionQuery query, CancellationToken ct) => executions.SearchAsync(query, ct);

    [HttpGet("options")]
    public Task<ExecutionOptions> Options([FromQuery] long? campaignId, CancellationToken ct) => executions.OptionsAsync(campaignId, ct);

    [HttpGet("{id:long}")]
    public Task<ExecutionDetail> Get(long id, CancellationToken ct) => executions.GetAsync(id, ct);

    [HttpPost]
    public async Task<object> Create(ExecutionRequest request, CancellationToken ct) => new { executionId = await executions.CreateAsync(request, ct) };

    [HttpPut("{id:long}")]
    public async Task<IActionResult> Update(long id, ExecutionRequest request, CancellationToken ct) { await executions.UpdateAsync(id, request, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await executions.DeleteAsync(id, ct); return NoContent(); }
}

/// <summary>Report definitions (Admin/Reports/*): sum and percentage reports, header edit for every type.</summary>
[ApiController]
[Route("api/planning/reports")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class ReportDefinitionsController(IReportDefinitionService reports) : ControllerBase
{
    [HttpGet]
    public Task<IReadOnlyList<ReportListItem>> Search([FromQuery] ReportQuery query, CancellationToken ct) => reports.SearchAsync(query, ct);

    [HttpGet("options")]
    public Task<ReportOptions> Options(CancellationToken ct) => reports.OptionsAsync(ct);

    [HttpGet("candidate-questions")]
    public Task<IReadOnlyList<LookupItem>> CandidateQuestions([FromQuery] long surveyId, CancellationToken ct) => reports.CandidateQuestionsAsync(surveyId, ct);

    [HttpGet("{id:long}")]
    public Task<ReportDetail> Get(long id, CancellationToken ct) => reports.GetAsync(id, ct);

    [HttpPost("sum")]
    public async Task<object> CreateSum(SumReportRequest request, CancellationToken ct) => new { reportId = await reports.CreateSumAsync(request, ct) };

    [HttpPost("percentage")]
    public async Task<object> CreatePercentage(PercentageReportRequest request, CancellationToken ct) => new { reportId = await reports.CreatePercentageAsync(request, ct) };

    [HttpPut("{id:long}/sum")]
    public async Task<IActionResult> UpdateSum(long id, SumReportRequest request, CancellationToken ct) { await reports.UpdateSumAsync(id, request, ct); return NoContent(); }

    [HttpPut("{id:long}/percentage")]
    public async Task<IActionResult> UpdatePercentage(long id, PercentageReportRequest request, CancellationToken ct) { await reports.UpdatePercentageAsync(id, request, ct); return NoContent(); }

    [HttpPut("{id:long}")]
    public async Task<IActionResult> UpdateHeader(long id, ReportHeaderRequest request, CancellationToken ct) { await reports.UpdateHeaderAsync(id, request, ct); return NoContent(); }

    [HttpPatch("{id:long}/active")]
    public async Task<IActionResult> SetActive(long id, [FromQuery] bool active, CancellationToken ct) { await reports.SetActiveAsync(id, active, ct); return NoContent(); }

    [HttpDelete("{id:long}")]
    public async Task<IActionResult> Delete(long id, CancellationToken ct) { await reports.DeleteAsync(id, ct); return NoContent(); }
}
