using KinAudits.Application.Common;

namespace KinAudits.Application.Planning;

// Execution definitions (legacy Admin/Execution/Executions, AddExecution, UpdateExecution; docs/business-rules/03 §2.8).
// The execution run (report-instance generation, parameters, Bold Reports rendering via IReportRenderer, zip, §2.9–2.10) is a later refactor wave.

/// <summary>PLN-130: statuses.statusTypeId 2.</summary>
public static class ExecutionStatus
{
    public const long StatusTypeId = 2;
    public const long Pending = 21, InProgress = 22, Done = 23, Error = 24;
}

/// <summary>PLN-120: intervalTypes.intervalTypeId.</summary>
public static class ExecutionInterval
{
    public const long Periods = 1, Schedules = 2, Dates = 3;
}

/// <summary>PLN-127 filters. <see cref="Year"/> + <see cref="Month"/> replace the legacy @date (matches the month of the start OR end time).</summary>
public record ExecutionQuery(long? DealId = null, long? CampaignId = null, int? Year = null, int? Month = null, long? StatusId = null);

/// <summary>
/// One row of BE_Execution_Search (schedule names are "monthName-year", as the SP builds them).
/// The *En fields are additions over the SP (which returns Arabic names only) so the English UI can show English names.
/// </summary>
public record ExecutionListItem(
    long ExecutionId, string ExecutionName, string ExecutionNameEn, long CampaignId, string CampaignName, long IntervalTypeId,
    long? FromPeriodId, long? ToPeriodId, string? FromPeriodName, string? ToPeriodName,
    long? FromScheduleId, long? ToScheduleId, string? FromScheduleName, string? ToScheduleName,
    DateOnly? FromDate, DateOnly? ToDate, DateTime ExecutionStartTime, DateTime? ExecutionEndTime,
    long StatusId, string StatusName, bool CanEdit, bool CanRun, bool CanDownload,
    string? CampaignNameEn = null, string? FromPeriodNameEn = null, string? ToPeriodNameEn = null,
    string? FromScheduleNameEn = null, string? ToScheduleNameEn = null);

/// <summary>BE_Execution_SelectbyId + BE_Execution_SelectDetailsById: the definition plus its reporting window (PLN-142).</summary>
public record ExecutionDetail(
    long ExecutionId, string ExecutionName, string ExecutionNameEn, long DealId, long CampaignId, string CampaignName, string CampaignNameEn,
    long IntervalTypeId, long? FromPeriodId, long? ToPeriodId, long? FromScheduleId, long? ToScheduleId, DateOnly? FromDate, DateOnly? ToDate,
    DateTime ExecutionStartTime, DateTime? ExecutionEndTime, long StatusId, string StatusName,
    bool? IsAutomatic, bool IsPublished, bool IsActive, string? HeaderNotes, string? Remarks,
    DateTime? WindowStart, DateTime? WindowEnd);

/// <summary>Only the fields of the chosen interval type are used; the others are stored as NULL.</summary>
public record ExecutionRequest(
    long CampaignId, long IntervalTypeId,
    long? FromPeriodId = null, long? ToPeriodId = null,
    long? FromScheduleId = null, long? ToScheduleId = null,
    DateOnly? FromDate = null, DateOnly? ToDate = null,
    string? HeaderNotes = null, string? Remarks = null);

public record ScheduleOption(long ScheduleId, int Year, int Month, string Name, string NameAr);

public record ExecutionOptions(
    IReadOnlyList<LookupItem> IntervalTypes, IReadOnlyList<LookupItem> Statuses,
    IReadOnlyList<LookupItem> Periods, IReadOnlyList<ScheduleOption> Schedules);

public interface IExecutionService
{
    Task<IReadOnlyList<ExecutionListItem>> SearchAsync(ExecutionQuery query, CancellationToken ct);
    Task<ExecutionDetail> GetAsync(long executionId, CancellationToken ct);
    Task<ExecutionOptions> OptionsAsync(long? campaignId, CancellationToken ct);
    Task<long> CreateAsync(ExecutionRequest request, CancellationToken ct);
    Task UpdateAsync(long executionId, ExecutionRequest request, CancellationToken ct);
    Task DeleteAsync(long executionId, CancellationToken ct);
}
