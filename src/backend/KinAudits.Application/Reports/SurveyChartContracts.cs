using KinAudits.Application.Common;

namespace KinAudits.Application.Reports;

// Survey charts rebuilt as API data for the Angular screens (pilot: legacy Manufacturers_YesNo_Chart.rdl,
// RPT-114 and catalogue row 37). The screens draw the chart and table; the API only returns the numbers.

/// <summary>A campaign that has completed visits, for the chart pickers.</summary>
public record ChartCampaign(long Id, string Name, string? NameEn, string DealName, string? DealNameEn);

/// <summary>What a campaign offers the manufacturer yes/no chart: its yes/no questions, manufacturers and months with completed visits.</summary>
public record ManufacturerYesNoOptions(IReadOnlyList<YesNoQuestion> Questions, IReadOnlyList<LookupItem> Manufacturers, IReadOnlyList<ReportMonth> Months);

/// <summary>A yes/no question and the campaign manufacturers answered for it in completed campaign visits.</summary>
public record YesNoQuestion(long Id, string Name, string? NameEn, IReadOnlyList<long> ManufacturerIds);

/// <summary>
/// Filters of the manufacturer yes/no chart. <c>Yes</c> picks the answer counted (legacy <c>@answer</c> نعم / لا, required).
/// <c>ManufacturerIds</c> empty = every manufacturer. <c>ChainId</c> takes a chain id or <see cref="Planning.ChainFilter"/>.AnyChain / NoChain.
/// The month range is required; the legacy period and free-date filters are not part of the pilot.
/// </summary>
public record ManufacturerYesNoQuery(
    long? CampaignId = null, long? QuestionId = null, bool Yes = true, long? FromScheduleId = null, long? ToScheduleId = null,
    IReadOnlyList<long>? ManufacturerIds = null, long? CityId = null, long? RegionId = null, long? DistrictId = null,
    long? ChainId = null, long? OutletTypeId = null);

/// <summary>A month of the range and its completed campaign visits (the legacy OutletCount, the percentage denominator).</summary>
public record YesNoChartMonth(long ScheduleId, int Year, int Month, string MonthName, string MonthNameEn, int Visits);

/// <summary>Completed visits in a month whose answer for the manufacturer matched (the legacy SUM(answer)).</summary>
public record YesNoChartCell(long ScheduleId, long ManufacturerId, int Visits);

/// <summary>
/// The chart data. Percentage = cell visits / month visits; a manufacturer's total = its visits over all months / all months' visits.
/// Manufacturers are ordered by their total, largest first; months with no completed visit are left out.
/// </summary>
public record ManufacturerYesNoChart(
    string Question, string? QuestionEn, IReadOnlyList<YesNoChartMonth> Months, IReadOnlyList<LookupItem> Manufacturers,
    IReadOnlyList<YesNoChartCell> Cells);

public interface ISurveyChartsService
{
    Task<IReadOnlyList<ChartCampaign>> CampaignsAsync(CancellationToken ct);
    Task<ManufacturerYesNoOptions> ManufacturerYesNoOptionsAsync(long campaignId, CancellationToken ct);
    Task<ManufacturerYesNoChart> ManufacturerYesNoAsync(ManufacturerYesNoQuery query, CancellationToken ct);
}
