using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Planning;
using KinAudits.Application.Reports;
using KinAudits.Infrastructure.Export;
using KinAudits.Infrastructure.Reporting;

namespace KinAudits.Api.Controllers;

/// <summary>Back-office reports: surveyors follow-up and the visits log (legacy Followup.rdl and VisitLog.rdl).</summary>
[ApiController]
[Route("api/reports")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class ReportsController(IReportsService reports, IVisitLogExcelExporter excel, IReportRenderer renderer) : ControllerBase
{
    /// <summary>
    /// Renders one of the RDL reports (Bold Reports, formerly SSRS) to a file: pdf, excel, word, powerpoint, csv or html.
    /// Repeat a parameter name for a multi-value parameter; a null value sends NULL.
    /// </summary>
    [HttpPost("render")]
    public async Task<IActionResult> Render(RenderReportRequest request, CancellationToken ct)
    {
        if (!Enum.TryParse<ReportFormat>(request.Format, ignoreCase: true, out var format))
            return ValidationProblem(new ValidationProblemDetails(new Dictionary<string, string[]>
                { ["format"] = ["Use pdf, excel, word, powerpoint, csv or html."] }));
        try
        {
            var file = await renderer.RenderAsync(request.Report, format,
                (request.Parameters ?? []).Select(p => KeyValuePair.Create(p.Name, p.Value)).ToList(), ct);
            return File(file.Content, file.ContentType, file.FileName);
        }
        catch (KeyNotFoundException)
        {
            return NotFound();
        }
    }

    [HttpGet("schedules")]
    public Task<IReadOnlyList<ReportMonth>> Schedules(CancellationToken ct) => reports.SchedulesAsync(ct);

    [HttpGet("follow-up")]
    public Task<FollowUpResult> FollowUp([FromQuery] FollowUpQuery query, CancellationToken ct) => reports.FollowUpAsync(query, ct);

    /// <summary>Completed visits with their answers as an .xlsx; the filters are those of visit review.</summary>
    [HttpPost("visit-log/export")]
    public async Task<IActionResult> VisitLog(VisitLogExportRequest request, CancellationToken ct)
    {
        var log = await reports.VisitLogAsync(request.Filters, ct);
        var bytes = excel.Export(log, request.Title ?? [], request.Arabic);
        return File(bytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "visits-log.xlsx");
    }
}

public record VisitLogExportRequest(VisitReviewQuery Filters, IReadOnlyList<string>? Title, bool Arabic = false);

public record RenderReportRequest(string Report, string Format, IReadOnlyList<RenderReportParameter>? Parameters);

public record RenderReportParameter(string Name, string? Value);
