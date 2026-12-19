using KinAudits.Application.Planning;

namespace KinAudits.Application.Reports;

/// <summary>A month that has planned visits, for the follow-up range pickers.</summary>
public record ReportMonth(long ScheduleId, int Year, int Month, string MonthName, string MonthNameEn);

/// <summary>
/// Surveyors follow-up (legacy Followup.rdl / RPT_Employees_Followup, RPT-119). The month range is required.
/// Unlike the legacy procedure, the campaign and deal filters are applied (D-27).
/// </summary>
public record FollowUpQuery(long? FromScheduleId = null, long? ToScheduleId = null, long? DealId = null, long? CampaignId = null, long? EmployeeId = null);

public record FollowUpMonth(long ScheduleId, int Year, int Month, int Done, int NotDone);

public record FollowUpRow(long EmployeeId, string EmployeeName, int Done, int NotDone, IReadOnlyList<FollowUpMonth> Months);

public record FollowUpResult(IReadOnlyList<FollowUpRow> Rows, int Done, int NotDone);

/// <summary>One completed visit with every recorded answer (legacy VisitLog.rdl and its sub-reports, RPT-118).</summary>
public record VisitLogEntry(VisitReviewRow Visit, string? OutletAddress, string Campaigns, IReadOnlyList<VisitAnswer> Answers);

public record VisitLog(IReadOnlyList<VisitLogEntry> Visits, int Total, bool Truncated);

public interface IReportsService
{
    Task<IReadOnlyList<ReportMonth>> SchedulesAsync(CancellationToken ct);
    Task<FollowUpResult> FollowUpAsync(FollowUpQuery query, CancellationToken ct);
    /// <summary>Completed visits matching the visit-review filters, with answers. At most <see cref="ReportsService.VisitLogLimit"/> visits.</summary>
    Task<VisitLog> VisitLogAsync(VisitReviewQuery query, CancellationToken ct);
}
