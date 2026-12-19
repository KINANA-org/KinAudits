using KinAudits.Application.Common;

namespace KinAudits.Application.Surveys;

// ------------------------------------------------------------------ choice lists (MD-240..248)

public record ChoiceListItem(long ChoiceListId, string Name, string? NameEn, bool IsAppRecord, bool IsActive, int Choices, int Questions);

public record ChoiceItem(long? ChoiceId, string Text, string TextEn);

public record ChoiceListDetail(long ChoiceListId, string Name, string? NameEn, string? Remarks, bool IsAppRecord, bool IsActive, IReadOnlyList<ChoiceItem> Choices, bool InUse);

/// <summary>Choices are saved in the given order. On update, a choice with an id is changed, one without is added, and a missing one is deleted.</summary>
public record ChoiceListRequest(string Name, string NameEn, string? Remarks, IReadOnlyList<ChoiceItem> Choices, bool IsActive = true);

// ------------------------------------------------------------------ questions (MD-250..261)

public record QuestionOptions(
    IReadOnlyList<LookupItem> QuestionTypes, IReadOnlyList<LookupItem> AnswerFormats, IReadOnlyList<LookupItem> ChoiceLists,
    IReadOnlyList<LookupItem> Surveys, IReadOnlyList<LookupItem> Questions);

public record QuestionListItem(
    long QuestionId, string Text, string TextEn, string ShortText, long QuestionTypeId, string TypeName, string TypeNameEn,
    IReadOnlyList<long> SurveyIds, bool IsCooler, bool IsAppRecord, bool IsActive);

public record QuestionDetail(
    long QuestionId, string Text, string TextEn, string ShortText, long QuestionTypeId, long AnswerFormatId, long? ChoiceListId,
    long? DependQuestionId, IReadOnlyList<long> SurveyIds, bool IsCooler, bool IsAppRecord, bool IsActive, string? Remarks,
    bool HasAnswers);

public record QuestionRequest(
    string Text, string TextEn, string ShortText, long? QuestionTypeId, long? AnswerFormatId, long? ChoiceListId,
    long? DependQuestionId, IReadOnlyList<long>? SurveyIds, bool IsCooler, string? Remarks, bool IsActive = true);

public interface ISurveyContentService
{
    Task<IReadOnlyList<ChoiceListItem>> ListChoiceListsAsync(string? search, string status, CancellationToken ct);
    Task<ChoiceListDetail> GetChoiceListAsync(long id, CancellationToken ct);
    Task<long> CreateChoiceListAsync(ChoiceListRequest request, CancellationToken ct);
    Task UpdateChoiceListAsync(long id, ChoiceListRequest request, CancellationToken ct);
    Task SetChoiceListActiveAsync(long id, bool active, CancellationToken ct);
    Task DeleteChoiceListAsync(long id, CancellationToken ct);

    Task<QuestionOptions> QuestionOptionsAsync(CancellationToken ct);
    Task<IReadOnlyList<QuestionListItem>> ListQuestionsAsync(string? search, long? questionTypeId, string status, CancellationToken ct);
    Task<QuestionDetail> GetQuestionAsync(long id, CancellationToken ct);
    Task<long> CreateQuestionAsync(QuestionRequest request, CancellationToken ct);
    Task UpdateQuestionAsync(long id, QuestionRequest request, CancellationToken ct);
    Task SetQuestionActiveAsync(long id, bool active, CancellationToken ct);
    Task DeleteQuestionAsync(long id, CancellationToken ct);
}
