using KinAudits.Application.Common;

namespace KinAudits.Application.Planning;

// Report definitions (legacy Admin/Reports/*; docs/business-rules/03 §2.11, PLN-170..175).

/// <summary>reportTypes ids that users can create, edit and delete; every other type is a system report.</summary>
public static class ReportTypeIds
{
    public const long Percentage = 7, Sum = 8;

    /// <summary>Questions with this answer format cannot be used by sum / percentage reports (PLN-172/173).</summary>
    public const long ExcludedAnswerFormat = 1;
}

/// <summary>PLN-170 filters. <see cref="Search"/> matches the Arabic or English name; null filters mean "all".</summary>
public record ReportQuery(long? SurveyId = null, string? Search = null, bool? IsActive = null, long? ReportTypeId = null);

/// <summary>One row of BE_Reports_Search.</summary>
public record ReportListItem(
    long ReportId, string ReportName, string ReportNameEn, long ReportTypeId, string ReportTypeName,
    bool IsAppRecord, bool IsActive, string Remarks, bool CanDelete);

public record ReportQuestionItem(long QuestionId, string QuestionText, string QuestionTextEn, long AnswerFormatId, bool IsSecond);

/// <summary>BE_Reports_SelectbyId + BE_Questions_SelectByReportId (ordered by questionOrder) + the report's surveys.</summary>
public record ReportDetail(
    long ReportId, string ReportName, string ReportNameEn, long ReportTypeId, string ReportTypeName, bool? HasAnswerChoices,
    bool IsAppRecord, bool IsDefault, bool IsActive, string? Remarks, IReadOnlyList<long> SurveyIds, IReadOnlyList<ReportQuestionItem> Questions,
    long? NumeratorQuestionId, long? DenominatorQuestionId);

public record ReportOptions(IReadOnlyList<LookupItem> ReportTypes, IReadOnlyList<LookupItem> Surveys);

/// <summary>PLN-172: one survey, at least two questions.</summary>
public record SumReportRequest(long SurveyId, string ReportName, string ReportNameEn, string? Remarks, IReadOnlyList<long> QuestionIds);

/// <summary>PLN-173: numerator and denominator must differ.</summary>
public record PercentageReportRequest(long SurveyId, string ReportName, string ReportNameEn, string? Remarks, long NumeratorQuestionId, long DenominatorQuestionId);

/// <summary>UpdateReport.aspx: name, English name, active flag and remarks only (any report type).</summary>
public record ReportHeaderRequest(string ReportName, string ReportNameEn, bool IsActive, string? Remarks);

public interface IReportDefinitionService
{
    Task<IReadOnlyList<ReportListItem>> SearchAsync(ReportQuery query, CancellationToken ct);
    Task<ReportDetail> GetAsync(long reportId, CancellationToken ct);
    Task<ReportOptions> OptionsAsync(CancellationToken ct);
    Task<IReadOnlyList<LookupItem>> CandidateQuestionsAsync(long surveyId, CancellationToken ct);

    Task<long> CreateSumAsync(SumReportRequest request, CancellationToken ct);
    Task<long> CreatePercentageAsync(PercentageReportRequest request, CancellationToken ct);
    Task UpdateSumAsync(long reportId, SumReportRequest request, CancellationToken ct);
    Task UpdatePercentageAsync(long reportId, PercentageReportRequest request, CancellationToken ct);
    Task UpdateHeaderAsync(long reportId, ReportHeaderRequest request, CancellationToken ct);
    Task SetActiveAsync(long reportId, bool active, CancellationToken ct);
    Task DeleteAsync(long reportId, CancellationToken ct);
}
