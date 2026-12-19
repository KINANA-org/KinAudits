using KinAudits.Application.Common;

namespace KinAudits.Application.Planning;

// Campaign wizard (legacy Admin/Campaign/AddCampaign.aspx, docs/business-rules/03 §2.2–2.4).

public record CampaignListItem(long CampaignId, string CampaignName, string CampaignNameEn, long DealId, string DealName, string? DealNameEn,
    string CustomerName, bool IsConfigured, bool IsActive, int Districts, int Manufacturers, int ReportSets, int Visits);

public record CampaignHeaderRequest(long DealId, string CampaignName, string CampaignNameEn, string? Remarks);

public record CampaignDetail(
    long CampaignId, long DealId, string DealName, string? DealNameEn, long CustomerId, string CampaignName, string CampaignNameEn,
    string? Remarks, bool IsConfigured, bool IsActive, bool IsPublished,
    CampaignScope Scope, IReadOnlyList<ReportSetItem> ReportSets, IReadOnlyList<PeriodItem> Periods, IReadOnlyList<long> ExportFormatIds);

/// <summary>Where (districts) and what (manufacturers / brands / products) the campaign covers.</summary>
public record CampaignScope(IReadOnlyList<long> DistrictIds, IReadOnlyList<long> ManufacturerIds, IReadOnlyList<long> BrandIds, IReadOnlyList<long> ProductIds);

public record ScopeSaveResult(CampaignScope Scope, IReadOnlyList<long> DistrictsKeptBecauseVisited);

// ---------- options for the wizard ----------

public record GeoNode(long Id, string Name, string? NameEn, IReadOnlyList<GeoNode> Children);
public record ProductNode(long Id, string Name, string? NameEn, IReadOnlyList<ProductNode> Children, string? Extra = null);

public record ScopeOptions(IReadOnlyList<GeoNode> Cities, IReadOnlyList<ProductNode> Manufacturers);

public record ReportOption(long ReportId, string ReportName, string ReportNameEn, long ReportTypeId, bool HasAnswerChoices,
    IReadOnlyList<LookupItem> Answers, int QuestionCount);

public record ReportSetOptions(
    IReadOnlyList<ReportOption> Reports, IReadOnlyList<LookupItem> CalculationMethods, IReadOnlyList<LookupItem> PresentationForms,
    IReadOnlyList<LookupItem> Chains, IReadOnlyList<LookupItem> OutletTypes, IReadOnlyList<LookupItem> ExportFormats);

// ---------- report sets ----------

public static class ChainFilter
{
    /// <summary>PLN-046 sentinels: all = NULL, −88 = outlets in any chain, −77 = outlets without a chain.</summary>
    public const long All = -99, AnyChain = -88, NoChain = -77;
}

public record ReportSetRequest(
    long SurveyId, long ReportId, string ReportSetName, string ReportSetNameEn,
    long? ChainId, long? OutletTypeId, string? Answer, long? CalculationMethodId, long? PresentationFormId,
    long? GroupedBy, long? HeaderGroupedBy, string? HeaderNotes, IReadOnlyList<long> EntityIds);

public record ReportSetItem(
    long ReportSetId, long SurveyId, long ReportId, string ReportName, string ReportNameEn, string ReportSetName, string ReportSetNameEn,
    long? ChainId, long? OutletTypeId, string? Answer, long? CalculationMethodId, long? PresentationFormId,
    long? GroupedBy, long? HeaderGroupedBy, string? HeaderNotes, IReadOnlyList<long> EntityIds, int QuestionLinks);

/// <summary>PLN-056: entities refused because they would exceed the mobile caps; the set is still saved.</summary>
public record ReportSetSaveResult(long ReportSetId, IReadOnlyList<string> CapExceeded);

// ---------- periods / formats ----------

public record PeriodRequest(string PeriodName, string PeriodNameEn, DateOnly FromDate, DateOnly ToDate, string? Remarks);
public record PeriodItem(long PeriodId, string PeriodName, string PeriodNameEn, DateOnly FromDate, DateOnly ToDate, bool IsActive, int Executions);

public record ConfigureRequest(IReadOnlyList<long> ExportFormatIds);

public interface ICampaignService
{
    Task<IReadOnlyList<CampaignListItem>> ListAsync(long? dealId, string? search, string status, CancellationToken ct);
    Task<CampaignDetail> GetAsync(long campaignId, CancellationToken ct);
    Task<long> CreateAsync(CampaignHeaderRequest request, CancellationToken ct);
    Task UpdateAsync(long campaignId, CampaignHeaderRequest request, CancellationToken ct);
    Task SetActiveAsync(long campaignId, bool active, CancellationToken ct);
    Task DeleteAsync(long campaignId, CancellationToken ct);

    Task<ScopeOptions> ScopeOptionsAsync(CancellationToken ct);
    Task<ScopeSaveResult> SaveScopeAsync(long campaignId, CampaignScope scope, CancellationToken ct);

    Task<ReportSetOptions> ReportSetOptionsAsync(long surveyId, CancellationToken ct);
    Task<ReportSetSaveResult> SaveReportSetAsync(long campaignId, long? reportSetId, ReportSetRequest request, CancellationToken ct);
    Task DeleteReportSetAsync(long campaignId, long reportSetId, CancellationToken ct);

    Task<long> SavePeriodAsync(long campaignId, long? periodId, PeriodRequest request, CancellationToken ct);
    Task DeletePeriodAsync(long campaignId, long periodId, CancellationToken ct);

    Task ConfigureAsync(long campaignId, ConfigureRequest request, CancellationToken ct);
}
