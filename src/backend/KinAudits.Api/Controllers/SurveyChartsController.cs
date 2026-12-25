using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using KinAudits.Api.Infrastructure;
using KinAudits.Application.Reports;

namespace KinAudits.Api.Controllers;

/// <summary>
/// Survey charts drawn by the Angular app (Syncfusion components) from API data, replacing the matching RDL reports.
/// Pilot: the manufacturer yes/no chart (legacy Manufacturers_YesNo_Chart.rdl).
/// </summary>
[ApiController]
[Route("api/reports/charts")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class SurveyChartsController(ISurveyChartsService charts, IConfiguration config) : ControllerBase
{
    /// <summary>
    /// The Syncfusion licence key for the browser components (<c>Syncfusion:LicenseKey</c>, from user secrets or the
    /// <c>Syncfusion__LicenseKey</c> environment variable). Syncfusion keys are client keys: they end up in the browser either way.
    /// Empty when not configured; the components then show Syncfusion's licence banner.
    /// </summary>
    [HttpGet("license")]
    public object License() => new { key = config["Syncfusion:LicenseKey"] ?? "" };

    [HttpGet("campaigns")]
    public Task<IReadOnlyList<ChartCampaign>> Campaigns(CancellationToken ct) => charts.CampaignsAsync(ct);

    [HttpGet("manufacturer-yes-no/options")]
    public Task<ManufacturerYesNoOptions> ManufacturerYesNoOptions([FromQuery] long campaignId, CancellationToken ct) =>
        charts.ManufacturerYesNoOptionsAsync(campaignId, ct);

    [HttpPost("manufacturer-yes-no")]
    public Task<ManufacturerYesNoChart> ManufacturerYesNo(ManufacturerYesNoQuery query, CancellationToken ct) =>
        charts.ManufacturerYesNoAsync(query, ct);
}
