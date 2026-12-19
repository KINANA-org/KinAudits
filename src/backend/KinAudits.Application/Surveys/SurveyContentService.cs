using System.Globalization;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Surveys;

/// <summary>
/// Choice lists (MD-240..248) and questions with their survey links and default report (MD-250..261).
/// Every save is one transaction (the legacy pages were not transactional).
/// </summary>
public sealed class SurveyContentService(IAppDbContext db) : ISurveyContentService
{
    /// <summary>MD-251: question types with special handling.</summary>
    public const long MultipleChoiceType = 1, YesNoType = 2;
    /// <summary>MD-251: the system Yes/No choice list and the text answer format forced for Yes/No questions.</summary>
    public const long YesNoChoiceList = 1, TextAnswerFormat = 1;

    private static readonly long[] AllowedSurveys = [SurveyIds.ManufacturerSurvey, SurveyIds.BrandSurvey, SurveyIds.ProductSurvey];

    // ================================================================== choice lists

    public async Task<IReadOnlyList<ChoiceListItem>> ListChoiceListsAsync(string? search, string status, CancellationToken ct)
    {
        var q = db.Set<ChoiceList>().AsNoTracking();
        q = status switch { "active" => q.Where(c => c.IsActive), "inactive" => q.Where(c => !c.IsActive), _ => q };
        if (!string.IsNullOrWhiteSpace(search))
        {
            var s = search.Trim();
            q = TextSearch.FitsVarchar(s)
                ? q.Where(c => c.ChoiceListName.Contains(s) || (c.ChoiceListNameEn != null && c.ChoiceListNameEn.Contains(s)))
                : q.Where(c => c.ChoiceListName.Contains(s));
        }
        // MD-247: ordered by id desc. The legacy paging did not work; lists are short, so all rows are returned.
        return await q.OrderByDescending(c => c.ChoiceListId)
            .Select(c => new ChoiceListItem(c.ChoiceListId, c.ChoiceListName, c.ChoiceListNameEn, c.IsAppRecord, c.IsActive,
                c.Choices.Count, c.Questions.Count))
            .ToListAsync(ct);
    }

    public async Task<ChoiceListDetail> GetChoiceListAsync(long id, CancellationToken ct)
    {
        var list = await db.Set<ChoiceList>().AsNoTracking().Include(c => c.Choices)
            .FirstOrDefaultAsync(c => c.ChoiceListId == id, ct) ?? throw new NotFoundException("Choice list", id);
        var inUse = await db.Set<Question>().AnyAsync(q => q.ChoiceListId == id, ct);
        var choices = list.Choices.OrderBy(c => c.ChoiceOrder ?? long.MaxValue).ThenBy(c => c.ChoiceId)
            .Select(c => new ChoiceItem(c.ChoiceId, c.ChoiceText, c.ChoiceTextEn)).ToList();
        return new ChoiceListDetail(list.ChoiceListId, list.ChoiceListName, list.ChoiceListNameEn, list.Remarks, list.IsAppRecord,
            list.IsActive, choices, inUse);
    }

    public async Task<long> CreateChoiceListAsync(ChoiceListRequest request, CancellationToken ct)
    {
        ValidateChoiceList(request);
        var list = new ChoiceList
        {
            ChoiceListName = request.Name.Trim(),
            ChoiceListNameEn = request.NameEn.Trim(),
            Remarks = Clean(request.Remarks),
            IsAppRecord = false, // MD-241
            IsActive = true,
        };
        var order = 1L;
        foreach (var c in request.Choices)
            list.Choices.Add(NewChoice(c, order++)); // MD-241: order = 1-based position

        await InTransactionAsync(async () =>
        {
            db.Set<ChoiceList>().Add(list);
            await db.SaveChangesAsync(ct);
        }, ct);
        return list.ChoiceListId;
    }

    public async Task UpdateChoiceListAsync(long id, ChoiceListRequest request, CancellationToken ct)
    {
        var list = await db.Set<ChoiceList>().Include(c => c.Choices).FirstOrDefaultAsync(c => c.ChoiceListId == id, ct)
                   ?? throw new NotFoundException("Choice list", id);
        // MD-242/243 locked system lists in the list and edit pages; D-23: UpdateChoices did not, so their choices could be changed.
        if (list.IsAppRecord) throw new BusinessRuleException("MD-242", "System choice lists cannot be changed.");
        ValidateChoiceList(request);

        var keepIds = request.Choices.Where(c => c.ChoiceId is not null).Select(c => c.ChoiceId!.Value).ToHashSet();
        if (keepIds.Except(list.Choices.Select(c => c.ChoiceId)).Any())
            throw new RequestValidationException(new Dictionary<string, string[]> { ["choices"] = ["A choice does not belong to this list."] });

        await InTransactionAsync(async () =>
        {
            list.ChoiceListName = request.Name.Trim();
            list.ChoiceListNameEn = request.NameEn.Trim();
            list.Remarks = Clean(request.Remarks);
            list.IsActive = request.IsActive;

            // MD-245: a removed choice is deleted. Answers store the choice text, not its id, so history is unaffected.
            foreach (var removed in list.Choices.Where(c => !keepIds.Contains(c.ChoiceId)).ToList())
                db.Set<Choice>().Remove(removed);

            // D-23: the order is renumbered 1..n from the saved order (legacy up/down could create duplicate orders).
            var order = 1L;
            foreach (var item in request.Choices)
            {
                if (item.ChoiceId is { } choiceId)
                {
                    var choice = list.Choices.First(c => c.ChoiceId == choiceId);
                    choice.ChoiceText = item.Text.Trim();
                    choice.ChoiceTextEn = item.TextEn.Trim();
                    choice.ChoiceValue = ChoiceValue(item.TextEn); // MD-245: recomputed on edit
                    choice.ChoiceOrder = order++;
                }
                else
                {
                    list.Choices.Add(NewChoice(item, order++)); // MD-244
                }
            }
            await db.SaveChangesAsync(ct);
        }, ct);
    }

    public async Task SetChoiceListActiveAsync(long id, bool active, CancellationToken ct)
    {
        var list = await db.Set<ChoiceList>().FirstOrDefaultAsync(c => c.ChoiceListId == id, ct) ?? throw new NotFoundException("Choice list", id);
        if (list.IsAppRecord) throw new BusinessRuleException("MD-242", "System choice lists cannot be changed.");
        list.IsActive = active;
        await db.SaveChangesAsync(ct);
    }

    public async Task DeleteChoiceListAsync(long id, CancellationToken ct)
    {
        var list = await db.Set<ChoiceList>().FirstOrDefaultAsync(c => c.ChoiceListId == id, ct) ?? throw new NotFoundException("Choice list", id);
        if (list.IsAppRecord) throw new BusinessRuleException("MD-242", "System choice lists cannot be deleted.");
        // MD-248: blocked while a question uses it; its choices cascade.
        if (await db.Set<Question>().AnyAsync(q => q.ChoiceListId == id, ct))
            throw new ConflictException("This choice list is used by questions and cannot be deleted. Freeze it instead.");
        db.Set<ChoiceList>().Remove(list);
        await db.SaveChangesAsync(ct);
    }

    private static void ValidateChoiceList(ChoiceListRequest r)
    {
        var errors = new Dictionary<string, List<string>>();
        Required(errors, "name", r.Name, 255);
        RequiredEn(errors, "nameEn", r.NameEn, 255);
        Optional(errors, "remarks", r.Remarks, 255);
        var choices = r.Choices ?? [];
        // MD-240: "يجب اضافة خيارين علي الاقل"
        if (choices.Count < 2) Add(errors, "choices", "Add at least two choices.");
        for (var i = 0; i < choices.Count; i++)
        {
            if (string.IsNullOrWhiteSpace(choices[i].Text) || choices[i].Text.Trim().Length > 255) Add(errors, $"choices[{i}].text", "Required, at most 255 characters.");
            if (string.IsNullOrWhiteSpace(choices[i].TextEn) || choices[i].TextEn.Trim().Length > 255 || !TextSearch.FitsVarchar(choices[i].TextEn))
                Add(errors, $"choices[{i}].textEn", "Required, Latin characters, at most 255 characters.");
        }
        var dupAr = choices.Where(c => !string.IsNullOrWhiteSpace(c.Text)).GroupBy(c => c.Text.Trim()).Any(g => g.Count() > 1);
        var dupEn = choices.Where(c => !string.IsNullOrWhiteSpace(c.TextEn)).GroupBy(c => c.TextEn.Trim(), StringComparer.OrdinalIgnoreCase).Any(g => g.Count() > 1);
        if (dupAr || dupEn) Add(errors, "choices", "Each choice must be different.");
        ThrowIfAny(errors);
    }

    private static Choice NewChoice(ChoiceItem c, long order) => new()
    {
        ChoiceText = c.Text.Trim(),
        ChoiceTextEn = c.TextEn.Trim(),
        ChoiceOrder = order,
        ChoiceValue = ChoiceValue(c.TextEn),
    };

    /// <summary>MD-244: choiceValue is the English text when it is an integer, otherwise NULL.</summary>
    private static string? ChoiceValue(string textEn) =>
        long.TryParse(textEn.Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out var n) ? n.ToString(CultureInfo.InvariantCulture) : null;

    // ================================================================== questions

    public async Task<QuestionOptions> QuestionOptionsAsync(CancellationToken ct)
    {
        var types = await db.Set<QuestionType>().AsNoTracking().Where(t => t.IsActive).OrderBy(t => t.QuestionTypeId)
            .Select(t => new LookupItem(t.QuestionTypeId, t.QuestionTypeName, t.QuestionTypeNameEn)).ToListAsync(ct);
        var formats = await db.Set<QuestionAnswerFormat>().AsNoTracking().Where(f => f.IsActive).OrderBy(f => f.AnswerFormatId)
            .Select(f => new LookupItem(f.AnswerFormatId, f.AnswerFormatName, f.AnswerFormatNameEn)).ToListAsync(ct);
        var lists = await db.Set<ChoiceList>().AsNoTracking().Where(c => c.IsActive).OrderBy(c => c.ChoiceListId)
            .Select(c => new LookupItem(c.ChoiceListId, c.ChoiceListName, c.ChoiceListNameEn)).ToListAsync(ct);
        // MD-252: all surveys except 2 (cooler questions are survey 1 with the cooler flag).
        var surveys = await db.Set<Survey>().AsNoTracking().Where(s => AllowedSurveys.Contains(s.SurveyId)).OrderBy(s => s.SurveyId)
            .Select(s => new LookupItem(s.SurveyId, s.SurveyName, s.SurveyNameEn)).ToListAsync(ct);
        // MD-250: any question can be the dependency, including inactive ones.
        var questions = await db.Set<Question>().AsNoTracking().OrderByDescending(q => q.QuestionId)
            .Select(q => new LookupItem(q.QuestionId, q.QuestionText, q.QuestionTextEn)).ToListAsync(ct);
        return new QuestionOptions(types, formats, lists, surveys, questions);
    }

    public async Task<IReadOnlyList<QuestionListItem>> ListQuestionsAsync(string? search, long? questionTypeId, string status, CancellationToken ct)
    {
        var q = db.Set<Question>().AsNoTracking();
        q = status switch { "active" => q.Where(x => x.IsActive), "inactive" => q.Where(x => !x.IsActive), _ => q };
        if (questionTypeId is { } typeId) q = q.Where(x => x.QuestionTypeId == typeId);
        if (!string.IsNullOrWhiteSpace(search))
        {
            // MD-259: matches the Ar text, En text or short text.
            var s = search.Trim();
            q = TextSearch.FitsVarchar(s)
                ? q.Where(x => x.QuestionText.Contains(s) || x.QuestionTextEn.Contains(s) || x.QuestionShortText.Contains(s))
                : q.Where(x => x.QuestionText.Contains(s) || x.QuestionShortText.Contains(s));
        }
        return await q.OrderByDescending(x => x.QuestionId)
            .Select(x => new QuestionListItem(x.QuestionId, x.QuestionText, x.QuestionTextEn, x.QuestionShortText, x.QuestionTypeId,
                x.QuestionType.QuestionTypeName, x.QuestionType.QuestionTypeNameEn,
                x.SurveysQuestions.Select(s => s.SurveyId).OrderBy(s => s).ToList(),
                x.SurveysQuestions.Any(s => s.IsCoolerQuestion),
                x.IsAppRecord == true, x.IsActive))
            .ToListAsync(ct);
    }

    public async Task<QuestionDetail> GetQuestionAsync(long id, CancellationToken ct)
    {
        var x = await db.Set<Question>().AsNoTracking().Include(q => q.SurveysQuestions)
            .FirstOrDefaultAsync(q => q.QuestionId == id, ct) ?? throw new NotFoundException("Question", id);
        return new QuestionDetail(x.QuestionId, x.QuestionText, x.QuestionTextEn, x.QuestionShortText, x.QuestionTypeId, x.AnswerFormatId,
            x.ChoiceListId, x.DependQuestionId, x.SurveysQuestions.Select(s => s.SurveyId).OrderBy(s => s).ToList(),
            x.SurveysQuestions.Any(s => s.IsCoolerQuestion), x.IsAppRecord == true, x.IsActive, x.Remarks, await HasAnswersAsync(id, ct));
    }

    public async Task<long> CreateQuestionAsync(QuestionRequest request, CancellationToken ct)
    {
        var (choiceListId, answerFormatId) = await ValidateQuestionAsync(request, null, ct);
        var surveyIds = request.SurveyIds!.Distinct().ToList();
        var isCooler = IsCoolerAllowed(surveyIds) && request.IsCooler;

        var question = new Question
        {
            QuestionText = request.Text.Trim(),
            QuestionTextEn = request.TextEn.Trim(),
            QuestionShortText = request.ShortText.Trim(),
            QuestionTypeId = request.QuestionTypeId!.Value,
            AnswerFormatId = answerFormatId,
            ChoiceListId = choiceListId,
            DependQuestionId = request.DependQuestionId,
            IsVisitLog = false, // MD-254
            IsAppRecord = false,
            IsActive = true,
            Remarks = Clean(request.Remarks),
        };

        await InTransactionAsync(async () =>
        {
            db.Set<Question>().Add(question);
            // MD-254 step 2: a default report named after the question, of the question's type.
            var report = new Report
            {
                ReportName = question.QuestionText,
                ReportNameEn = question.QuestionTextEn,
                ReportTypeId = question.QuestionTypeId,
                IsAppRecord = false,
                IsDefault = true,
                IsActive = true,
                Remarks = question.Remarks,
            };
            db.Set<Report>().Add(report);
            await db.SaveChangesAsync(ct);

            db.Set<ReportsQuestion>().Add(new ReportsQuestion { ReportId = report.ReportId, QuestionId = question.QuestionId, IsRequiredQuestion = true, QuestionOrder = false });
            foreach (var surveyId in surveyIds)
                AddSurveyLink(question.QuestionId, report.ReportId, surveyId, isCooler);
            await db.SaveChangesAsync(ct);
        }, ct);
        // MD-255: existing manufacturers/brands/products are not linked to the new question (only ones created later).
        return question.QuestionId;
    }

    public async Task UpdateQuestionAsync(long id, QuestionRequest request, CancellationToken ct)
    {
        var question = await db.Set<Question>().Include(q => q.SurveysQuestions).FirstOrDefaultAsync(q => q.QuestionId == id, ct)
                       ?? throw new NotFoundException("Question", id);
        // MD-256: the type cannot be changed.
        if (request.QuestionTypeId is { } t && t != question.QuestionTypeId)
            throw new BusinessRuleException("MD-256", "The question type cannot be changed.");
        request = request with { QuestionTypeId = question.QuestionTypeId };
        var (choiceListId, answerFormatId) = await ValidateQuestionAsync(request, id, ct);

        var linked = question.SurveysQuestions.Select(s => s.SurveyId).ToHashSet();
        var linkedCooler = question.SurveysQuestions.Any(s => s.IsCoolerQuestion);
        // MD-256: linked surveys cannot be unlinked; new ones can be added. A cooler question keeps its surveys and flag.
        var requested = request.SurveyIds!.Distinct().ToList();
        if (linked.Except(requested).Any())
            throw new BusinessRuleException("MD-256", "A survey linked to the question cannot be removed.");
        var added = requested.Except(linked).ToList();
        if (linkedCooler && added.Count > 0)
            throw new BusinessRuleException("MD-256", "The surveys of a cooler question cannot be changed.");

        await InTransactionAsync(async () =>
        {
            question.QuestionText = request.Text.Trim();
            question.QuestionTextEn = request.TextEn.Trim();
            question.QuestionShortText = request.ShortText.Trim();
            question.AnswerFormatId = answerFormatId;
            question.ChoiceListId = choiceListId;
            question.DependQuestionId = request.DependQuestionId;
            question.IsActive = request.IsActive;
            question.Remarks = Clean(request.Remarks);
            // D-22: IsAppRecord and IsVisitLog are kept (the legacy update reset them to 0).

            if (added.Count > 0)
            {
                // D-28 / MD-258: the legacy page crashed without a default report; one is created when missing.
                var reportId = await db.Set<ReportsQuestion>()
                    .Where(rq => rq.QuestionId == id && rq.Report.IsDefault)
                    .Select(rq => (long?)rq.ReportId).FirstOrDefaultAsync(ct);
                if (reportId is null)
                {
                    var report = new Report
                    {
                        ReportName = question.QuestionText, ReportNameEn = question.QuestionTextEn, ReportTypeId = question.QuestionTypeId,
                        IsAppRecord = false, IsDefault = true, IsActive = true,
                    };
                    db.Set<Report>().Add(report);
                    await db.SaveChangesAsync(ct);
                    db.Set<ReportsQuestion>().Add(new ReportsQuestion { ReportId = report.ReportId, QuestionId = id, IsRequiredQuestion = true });
                    reportId = report.ReportId;
                }
                foreach (var surveyId in added)
                    AddSurveyLink(id, reportId.Value, surveyId, isCooler: false);
            }
            await db.SaveChangesAsync(ct);
        }, ct);
    }

    public async Task SetQuestionActiveAsync(long id, bool active, CancellationToken ct)
    {
        // MD-259: the toggle is allowed for system questions too.
        var question = await db.Set<Question>().FirstOrDefaultAsync(q => q.QuestionId == id, ct) ?? throw new NotFoundException("Question", id);
        question.IsActive = active;
        await db.SaveChangesAsync(ct);
    }

    public async Task DeleteQuestionAsync(long id, CancellationToken ct)
    {
        var question = await db.Set<Question>().FirstOrDefaultAsync(q => q.QuestionId == id, ct) ?? throw new NotFoundException("Question", id);
        // MD-259: system questions cannot be deleted.
        if (question.IsAppRecord == true) throw new BusinessRuleException("MD-259", "System questions cannot be deleted.");
        // MD-260: blocked by dependent questions and by survey answers (FK, no cascade). Checked up front for a clear message.
        if (await db.Set<Question>().AnyAsync(q => q.DependQuestionId == id, ct))
            throw new ConflictException("Other questions depend on this question.");
        if (await HasAnswersAsync(id, ct))
            throw new ConflictException("This question has answers from visits. Freeze it instead.");

        await InTransactionAsync(async () =>
        {
            // D-21: delete only this question's own default reports (the legacy SP deleted every report without questions).
            var ownReports = await db.Set<ReportsQuestion>()
                .Where(rq => rq.QuestionId == id && rq.Report.IsDefault && !rq.Report.IsAppRecord
                             && !db.Set<ReportsQuestion>().Any(o => o.ReportId == rq.ReportId && o.QuestionId != id))
                .Select(rq => rq.ReportId).ToListAsync(ct);

            // MD-260: links to surveys, reports, manufacturers/brands/products and campaigns cascade in the database.
            db.Set<Question>().Remove(question);
            await db.SaveChangesAsync(ct);
            if (ownReports.Count > 0)
                await db.Set<Report>().Where(r => ownReports.Contains(r.ReportId)).ExecuteDeleteAsync(ct);
        }, ct);
    }

    private async Task<(long? ChoiceListId, long AnswerFormatId)> ValidateQuestionAsync(QuestionRequest r, long? id, CancellationToken ct)
    {
        var errors = new Dictionary<string, List<string>>();
        Required(errors, "text", r.Text, 255);
        RequiredEn(errors, "textEn", r.TextEn, 255);
        Required(errors, "shortText", r.ShortText, 50); // MD-250: column max 50
        Optional(errors, "remarks", r.Remarks, 255);

        if (r.QuestionTypeId is null || !await db.Set<QuestionType>().AnyAsync(t => t.QuestionTypeId == r.QuestionTypeId, ct))
            Add(errors, "questionTypeId", "Choose a question type.");

        // MD-251: type 1 requires a choice list; type 2 forces the Yes/No list and the text format; other types have no list.
        long? choiceListId = null;
        var answerFormatId = r.AnswerFormatId ?? 0;
        switch (r.QuestionTypeId)
        {
            case MultipleChoiceType:
                if (r.ChoiceListId is null || !await db.Set<ChoiceList>().AnyAsync(c => c.ChoiceListId == r.ChoiceListId, ct))
                    Add(errors, "choiceListId", "Choose a choice list.");
                choiceListId = r.ChoiceListId;
                break;
            case YesNoType:
                choiceListId = YesNoChoiceList;
                answerFormatId = TextAnswerFormat;
                break;
        }
        if (!await db.Set<QuestionAnswerFormat>().AnyAsync(f => f.AnswerFormatId == answerFormatId, ct))
            Add(errors, "answerFormatId", "Choose an answer format.");

        if (r.DependQuestionId is { } dep)
        {
            if (dep == id) Add(errors, "dependQuestionId", "A question cannot depend on itself.");
            else if (!await db.Set<Question>().AnyAsync(q => q.QuestionId == dep, ct)) Add(errors, "dependQuestionId", "Unknown question.");
        }

        var surveys = r.SurveyIds ?? [];
        if (surveys.Count == 0) Add(errors, "surveyIds", "Choose at least one survey."); // MD-250
        else if (surveys.Any(s => !AllowedSurveys.Contains(s))) Add(errors, "surveyIds", "Unknown survey.");
        // MD-253: the cooler flag needs exactly the manufacturer survey.
        if (r.IsCooler && !IsCoolerAllowed(surveys)) Add(errors, "isCooler", "A cooler question must be linked to the manufacturer survey only.");

        ThrowIfAny(errors);
        return (choiceListId, answerFormatId);
    }

    private static bool IsCoolerAllowed(IReadOnlyCollection<long> surveyIds) =>
        surveyIds.Distinct().Count() == 1 && surveyIds.First() == SurveyIds.ManufacturerSurvey;

    /// <summary>MD-254 step 4: surveysQuestions and surveysReports; the cooler flag is only set for survey 1.</summary>
    private void AddSurveyLink(long questionId, long reportId, long surveyId, bool isCooler)
    {
        var cooler = isCooler && surveyId == SurveyIds.ManufacturerSurvey;
        db.Set<SurveysQuestion>().Add(new SurveysQuestion { SurveyId = surveyId, QuestionId = questionId, QuestionOrder = 0, IsCoolerQuestion = cooler });
        db.Set<SurveysReport>().Add(new SurveysReport { SurveyId = surveyId, ReportId = reportId, IsCoolerReport = cooler });
    }

    private async Task<bool> HasAnswersAsync(long questionId, CancellationToken ct) =>
        await db.Set<ManufacturersSurvey>().AnyAsync(a => a.SurveyQuestion.QuestionId == questionId, ct)
        || await db.Set<BrandsSurvey>().AnyAsync(a => a.SurveyQuestion.QuestionId == questionId, ct)
        || await db.Set<ProductsSurvey>().AnyAsync(a => a.SurveyQuestion.QuestionId == questionId, ct);

    // ================================================================== helpers

    private async Task InTransactionAsync(Func<Task> work, CancellationToken ct)
    {
        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await db.Database.BeginTransactionAsync(ct);
            await work();
            await tx.CommitAsync(ct);
        });
    }

    private static void Required(Dictionary<string, List<string>> errors, string field, string? value, int max)
    {
        if (string.IsNullOrWhiteSpace(value)) Add(errors, field, "Required.");
        else Optional(errors, field, value, max);
    }

    /// <summary>English columns are varchar: only Latin-1 text can be stored.</summary>
    private static void RequiredEn(Dictionary<string, List<string>> errors, string field, string? value, int max)
    {
        Required(errors, field, value, max);
        if (!string.IsNullOrWhiteSpace(value) && !TextSearch.FitsVarchar(value)) Add(errors, field, "Use English (Latin) characters.");
    }

    private static void Optional(Dictionary<string, List<string>> errors, string field, string? value, int max)
    {
        if (value is not null && value.Trim().Length > max) Add(errors, field, $"At most {max} characters.");
    }

    private static void Add(Dictionary<string, List<string>> errors, string field, string message)
    {
        if (!errors.TryGetValue(field, out var list)) errors[field] = list = [];
        list.Add(message);
    }

    private static void ThrowIfAny(Dictionary<string, List<string>> errors)
    {
        if (errors.Count > 0) throw new RequestValidationException(errors.ToDictionary(e => e.Key, e => e.Value.ToArray()));
    }

    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
