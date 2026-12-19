using KinAudits.Application.Common;

namespace KinAudits.Application.Planning;

// Visit planning (legacy Admin/Visit/Visits.aspx) and review (VisitReview.aspx). docs/business-rules/03 §2.6–2.7.

public record MonthRef(int Year, int Month);

public record PlanVisit(long VisitId, long OutletId, string OutletName, string? OutletNameEn, long VisitFreqNo, long StatusId, string StatusName,
    string? StatusNameEn, DateTime AssignedDate, IReadOnlyList<LookupItem> Campaigns);

public record PlanDistrict(long DistrictId, string DistrictName, string? DistrictNameEn, IReadOnlyList<PlanVisit> Visits);

public record SurveyorPlan(long? ScheduleId, bool ScheduleActive, int Total, int Completed, IReadOnlyList<PlanDistrict> Districts);

public record OutletSearch(int Year, int Month, long DistrictId, long? OutletTypeId, long? ChainId, string? Name);

public record PlanOutlet(long OutletId, string OutletName, string? OutletNameEn, string? Address, string OutletTypeName, string? ChainName, bool Assigned);

public record OutletDistrict(long DistrictId, string DistrictName, string? DistrictNameEn, int Assigned, IReadOnlyList<PlanOutlet> Outlets);

public record AssignRequest(long EmployeeId, int Year, int Month, long CampaignId, IReadOnlyList<long> OutletIds);
public record VisitIdsRequest(IReadOnlyList<long> VisitIds);
public record ReassignRequest(IReadOnlyList<long> VisitIds, long EmployeeId);
public record CopyRequest(IReadOnlyList<long> VisitIds, int Year, int Month);
public record VisitCampaignRequest(IReadOnlyList<long> VisitIds, long CampaignId);

/// <summary>Counts of what a bulk action did; Skipped lists ids that were refused (with the reason code).</summary>
public record BulkResult(int Done, IReadOnlyList<long> Skipped, string? SkipReason = null);

// ---------- review ----------

public record VisitReviewQuery(
    int Page = 1, int PageSize = 20, long? StatusId = null, long? EmployeeId = null, long? CityId = null, long? RegionId = null,
    long? DistrictId = null, long? OutletTypeId = null, long? ChainId = null, long? DealId = null, long? CampaignId = null,
    string? OutletName = null, DateOnly? DateFrom = null, DateOnly? DateTo = null);

public record VisitReviewRow(long VisitId, string EmployeeName, string OutletName, string? OutletNameEn, string CityName, string RegionName,
    string DistrictName, string OutletTypeName, string? ChainName, long StatusId, string StatusName, string? StatusNameEn,
    long VisitFreqNo, int Year, int Month, DateTime? StartTime, DateTime? EndTime);

public record VisitAnswer(string Group, string Entity, string? EntityEn, string Question, string? QuestionEn, string Answer, string? AnswerEn, long? CoolerNo);

public record VisitDetailView(VisitReviewRow Visit, string? OutletAddress, IReadOnlyList<LookupItem> Campaigns,
    double? StartLatitude, double? StartLongitude, double? EndLatitude, double? EndLongitude, string? SurveyorComments,
    IReadOnlyList<VisitAnswer> Answers);

public interface IVisitPlanningService
{
    Task<IReadOnlyList<LookupItem>> SurveyorsAsync(CancellationToken ct);
    Task<IReadOnlyList<LookupItem>> CampaignOptionsAsync(long? dealId, CancellationToken ct);
    Task<SurveyorPlan> GetPlanAsync(long employeeId, MonthRef month, CancellationToken ct);
    Task<IReadOnlyList<OutletDistrict>> SearchOutletsAsync(OutletSearch search, CancellationToken ct);
    Task<BulkResult> AssignAsync(AssignRequest request, CancellationToken ct);
    Task<BulkResult> RemoveAsync(VisitIdsRequest request, CancellationToken ct);
    Task<BulkResult> ReassignAsync(ReassignRequest request, CancellationToken ct);
    Task<BulkResult> CopyAsync(CopyRequest request, CancellationToken ct);
    Task<BulkResult> AddCampaignAsync(VisitCampaignRequest request, CancellationToken ct);
    Task<BulkResult> RemoveCampaignAsync(VisitCampaignRequest request, CancellationToken ct);

    Task<PagedResult<VisitReviewRow>> ReviewAsync(VisitReviewQuery query, CancellationToken ct);
    Task<VisitDetailView> GetVisitAsync(long visitId, CancellationToken ct);
}
