using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Planning;

/// <summary>
/// Port of Admin/Reports (Reports, AddSumReport, AddPercentageReport, UpdateSumReport, UpdatePercentageReport, UpdateReport) and its procedures:
/// BE_Reports_Search / _SelectbyId / _Insert / _Update / _Delete / _ActivateDeactivate, BE_ReportType_SelectAll,
/// BE_ReportsQuestion_Insert / _DeletebyReportId, BE_SurveyReports_Insert, BE_Questions_SelectAllbySurveyId, BE_Questions_SelectByReportId.
/// Rule ids: docs/business-rules/03-planning-campaigns-executions.md §2.11. The report data procedures (RPT_*, used by the Bold Reports RDL files, §2.12) stay in the database.
/// </summary>
public sealed class ReportDefinitionService(IAppDbContext db) : IReportDefinitionService
{
    private const int MaxName = 255;

    // ================================================================== list (BE_Reports_Search, PLN-170/171)

    public async Task<IReadOnlyList<ReportListItem>> SearchAsync(ReportQuery query, CancellationToken ct)
    {
        var q = db.Set<Report>().AsNoTracking();
        // The SP inner-joins surveysReports (then DISTINCT): a report with no survey link is never listed. EXISTS gives the same rows without DISTINCT.
        q = query.SurveyId is { } surveyId
            ? q.Where(r => r.SurveysReports.Any(s => s.SurveyId == surveyId))
            : q.Where(r => r.SurveysReports.Any());
        if (query.ReportTypeId is { } typeId) q = q.Where(r => r.ReportTypeId == typeId);
        if (query.IsActive is { } active) q = q.Where(r => r.IsActive == active);
        if (!string.IsNullOrWhiteSpace(query.Search))
        {
            var s = query.Search.Trim();
            var en = TextSearch.FitsVarchar(s);
            q = q.Where(r => r.ReportName.Contains(s) || (en && r.ReportNameEn.Contains(s)));
        }

        return await q.OrderByDescending(r => r.ReportId)
            .Select(r => new ReportListItem(r.ReportId, r.ReportName, r.ReportNameEn, r.ReportTypeId, r.ReportType.ReportTypeName,
                r.IsAppRecord, r.IsActive, r.Remarks ?? "",
                r.ReportTypeId == ReportTypeIds.Percentage || r.ReportTypeId == ReportTypeIds.Sum))
            .ToListAsync(ct);
    }

    // ================================================================== detail

    public async Task<ReportDetail> GetAsync(long reportId, CancellationToken ct)
    {
        var r = await db.Set<Report>().AsNoTracking()
            .Where(x => x.ReportId == reportId)
            .Select(x => new
            {
                x.ReportId, x.ReportName, x.ReportNameEn, x.ReportTypeId, x.ReportType.ReportTypeName, x.ReportType.HasAnswerChoices,
                x.IsAppRecord, x.IsDefault, x.IsActive, x.Remarks,
                SurveyIds = x.SurveysReports.OrderBy(s => s.SurveyId).Select(s => s.SurveyId).ToList(),
                // BE_Questions_SelectByReportId: ORDER BY questionOrder (a bit); questionId added as a stable tie-break.
                Questions = x.ReportsQuestions.OrderBy(q => q.QuestionOrder).ThenBy(q => q.QuestionId)
                    .Select(q => new ReportQuestionItem(q.QuestionId, q.Question.QuestionText, q.Question.QuestionTextEn, q.Question.AnswerFormatId, q.QuestionOrder))
                    .ToList(),
            })
            // Single query on purpose: a report has 1-2 survey links and a few questions, so the join product is tiny
            // (AsSplitQuery would also need the Relational package in this layer).
            .FirstOrDefaultAsync(ct) ?? throw new NotFoundException("Report", reportId);

        // fix D-32: numerator / denominator come from questionOrder (0 / 1), not from the row position.
        long? numerator = null, denominator = null;
        if (r.ReportTypeId == ReportTypeIds.Percentage)
        {
            numerator = r.Questions.FirstOrDefault(q => !q.IsSecond)?.QuestionId;
            denominator = r.Questions.FirstOrDefault(q => q.IsSecond)?.QuestionId;
        }

        return new ReportDetail(r.ReportId, r.ReportName, r.ReportNameEn, r.ReportTypeId, r.ReportTypeName, r.HasAnswerChoices,
            r.IsAppRecord, r.IsDefault, r.IsActive, r.Remarks, r.SurveyIds, r.Questions, numerator, denominator);
    }

    // ================================================================== options

    public async Task<ReportOptions> OptionsAsync(CancellationToken ct)
    {
        // BE_ReportType_SelectAll (no filter)
        var types = await db.Set<ReportType>().AsNoTracking().OrderBy(t => t.ReportTypeId)
            .Select(t => new LookupItem(t.ReportTypeId, t.ReportTypeName, t.ReportTypeNameEn)).ToListAsync(ct);
        var surveys = await db.Set<Survey>().AsNoTracking().Where(s => s.IsActive).OrderBy(s => s.SurveyId)
            .Select(s => new LookupItem(s.SurveyId, s.SurveyName, s.SurveyNameEn)).ToListAsync(ct);
        return new ReportOptions(types, surveys);
    }

    /// <summary>BE_Questions_SelectAllbySurveyId, minus answer format 1 (the page filtered it in C#, PLN-172/173).</summary>
    public async Task<IReadOnlyList<LookupItem>> CandidateQuestionsAsync(long surveyId, CancellationToken ct) =>
        await CandidateQuery(surveyId).OrderBy(sq => sq.QuestionOrder).ThenBy(sq => sq.QuestionId)
            .Select(sq => new LookupItem(sq.QuestionId, sq.Question.QuestionText, sq.Question.QuestionTextEn))
            .ToListAsync(ct);

    // ================================================================== create (PLN-172/173)

    public async Task<long> CreateSumAsync(SumReportRequest r, CancellationToken ct)
    {
        var questionIds = r.QuestionIds.Distinct().ToList();
        await ValidateAsync(r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks, ct, sum: questionIds);
        var report = NewReport(ReportTypeIds.Sum, r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks);
        foreach (var q in questionIds) report.ReportsQuestions.Add(new ReportsQuestion { QuestionId = q, IsRequiredQuestion = true, QuestionOrder = false });
        db.Set<Report>().Add(report);
        await db.SaveChangesAsync(ct); // one SaveChanges = one transaction (legacy: three separate SP calls)
        return report.ReportId;
    }

    public async Task<long> CreatePercentageAsync(PercentageReportRequest r, CancellationToken ct)
    {
        await ValidateAsync(r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks, ct, numerator: r.NumeratorQuestionId, denominator: r.DenominatorQuestionId);
        var report = NewReport(ReportTypeIds.Percentage, r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks);
        report.ReportsQuestions.Add(new ReportsQuestion { QuestionId = r.NumeratorQuestionId, IsRequiredQuestion = true, QuestionOrder = false });
        report.ReportsQuestions.Add(new ReportsQuestion { QuestionId = r.DenominatorQuestionId, IsRequiredQuestion = true, QuestionOrder = true });
        db.Set<Report>().Add(report);
        await db.SaveChangesAsync(ct);
        return report.ReportId;
    }

    private static Report NewReport(long typeId, long surveyId, string name, string nameEn, string? remarks)
    {
        var report = new Report
        {
            ReportName = name.Trim(), ReportNameEn = nameEn.Trim(), ReportTypeId = typeId,
            IsAppRecord = false, IsDefault = false, IsActive = true, Remarks = Blank(remarks),
        };
        report.SurveysReports.Add(new SurveysReport { SurveyId = surveyId, IsCoolerReport = false });
        return report;
    }

    // ================================================================== update (PLN-174, UpdateReport)

    public async Task UpdateSumAsync(long reportId, SumReportRequest r, CancellationToken ct)
    {
        var report = await LoadEditableAsync(reportId, ReportTypeIds.Sum, r.SurveyId, ct);
        var questionIds = r.QuestionIds.Distinct().ToList();
        await ValidateAsync(r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks, ct, sum: questionIds);
        SetHeader(report, r.ReportName, r.ReportNameEn, r.Remarks);
        ReplaceQuestions(report, questionIds.Select(q => (q, false)));
        await db.SaveChangesAsync(ct);
    }

    public async Task UpdatePercentageAsync(long reportId, PercentageReportRequest r, CancellationToken ct)
    {
        var report = await LoadEditableAsync(reportId, ReportTypeIds.Percentage, r.SurveyId, ct);
        await ValidateAsync(r.SurveyId, r.ReportName, r.ReportNameEn, r.Remarks, ct, numerator: r.NumeratorQuestionId, denominator: r.DenominatorQuestionId);
        SetHeader(report, r.ReportName, r.ReportNameEn, r.Remarks);
        ReplaceQuestions(report, [(r.NumeratorQuestionId, false), (r.DenominatorQuestionId, true)]);
        await db.SaveChangesAsync(ct);
    }

    /// <summary>BE_Reports_Update: name, English name, active flag, remarks.</summary>
    public async Task UpdateHeaderAsync(long reportId, ReportHeaderRequest r, CancellationToken ct)
    {
        var report = await db.Set<Report>().FirstOrDefaultAsync(x => x.ReportId == reportId, ct) ?? throw new NotFoundException("Report", reportId);
        ValidateNames(r.ReportName, r.ReportNameEn, r.Remarks);
        report.ReportName = r.ReportName.Trim();
        report.ReportNameEn = r.ReportNameEn.Trim();
        report.IsActive = r.IsActive;
        report.Remarks = Blank(r.Remarks);
        await db.SaveChangesAsync(ct);
    }

    /// <summary>BE_Reports_ActivateDeactivate.</summary>
    public async Task SetActiveAsync(long reportId, bool active, CancellationToken ct)
    {
        var n = await db.Set<Report>().Where(x => x.ReportId == reportId).ExecuteUpdateAsync(s => s.SetProperty(x => x.IsActive, active), ct);
        if (n == 0) throw new NotFoundException("Report", reportId);
    }

    // ================================================================== delete (BE_Reports_Delete, PLN-171)

    public async Task DeleteAsync(long reportId, CancellationToken ct)
    {
        var typeId = await db.Set<Report>().Where(x => x.ReportId == reportId).Select(x => (long?)x.ReportTypeId).FirstOrDefaultAsync(ct)
            ?? throw new NotFoundException("Report", reportId);
        // PLN-171 (was enforced by the grid only): only sum and percentage reports can be deleted.
        if (typeId is not (ReportTypeIds.Percentage or ReportTypeIds.Sum))
            throw new BusinessRuleException("PLN-171", "لا يمكن حذف تقارير النظام / Only sum and percentage reports can be deleted.");
        // fix: surveysReports -> reportSets -> executionReportsInstances all cascade, so the legacy delete silently removed every
        // campaign report set (and generated report) built on this report. Refused instead.
        if (await db.Set<ReportSet>().AnyAsync(rs => rs.SurveyReport.ReportId == reportId, ct))
            throw new ConflictException("التقرير مستخدم في مجموعات تقارير / The report is used by campaign report sets and cannot be deleted.");
        // reportsQuestions and surveysReports go through FK ON DELETE CASCADE, as in legacy.
        await db.Set<Report>().Where(x => x.ReportId == reportId).ExecuteDeleteAsync(ct);
    }

    // ================================================================== helpers

    private IQueryable<SurveysQuestion> CandidateQuery(long surveyId) =>
        db.Set<SurveysQuestion>().AsNoTracking()
            .Where(sq => sq.SurveyId == surveyId && sq.Question.AnswerFormatId != ReportTypeIds.ExcludedAnswerFormat);

    private async Task ValidateAsync(long surveyId, string name, string nameEn, string? remarks, CancellationToken ct,
        IReadOnlyList<long>? sum = null, long? numerator = null, long? denominator = null)
    {
        ValidateNames(name, nameEn, remarks);
        var errors = new Dictionary<string, string[]>();
        if (!await db.Set<Survey>().AnyAsync(s => s.SurveyId == surveyId, ct)) errors["surveyId"] = ["الاستبيان مطلوب / Survey is required"];

        var wanted = sum?.ToList() ?? [numerator!.Value, denominator!.Value];
        if (sum is not null && sum.Count < 2) errors["questionIds"] = ["يجب اختيار سؤالين على الأقل / Select at least two questions"]; // PLN-172
        if (sum is null && numerator == denominator) errors["denominatorQuestionId"] = ["البسط والمقام يجب أن يختلفا / Numerator and denominator must differ"]; // PLN-173

        if (errors.Count == 0)
        {
            var valid = await CandidateQuery(surveyId).Where(sq => wanted.Contains(sq.QuestionId)).Select(sq => sq.QuestionId).ToListAsync(ct);
            var invalid = wanted.Except(valid).ToList();
            if (invalid.Count > 0) errors[sum is null ? "numeratorQuestionId" : "questionIds"] = [$"Questions not usable for this survey: {string.Join(", ", invalid)}"];
        }
        if (errors.Count > 0) throw new RequestValidationException(errors);
    }

    private static void ValidateNames(string? name, string? nameEn, string? remarks)
    {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(name)) errors["reportName"] = ["الاسم بالعربية مطلوب"];
        else if (name.Trim().Length > MaxName) errors["reportName"] = ["255 characters at most"];
        if (string.IsNullOrWhiteSpace(nameEn)) errors["reportNameEn"] = ["English name is required"];
        else if (nameEn.Trim().Length > MaxName) errors["reportNameEn"] = ["255 characters at most"];
        else if (!TextSearch.FitsVarchar(nameEn)) errors["reportNameEn"] = ["The English name must be English text"]; // varchar column (PLN-175)
        if (remarks?.Trim().Length > MaxName) errors["remarks"] = ["255 characters at most"];
        if (errors.Count > 0) throw new RequestValidationException(errors);
    }

    private async Task<Report> LoadEditableAsync(long reportId, long typeId, long surveyId, CancellationToken ct)
    {
        var report = await db.Set<Report>().Include(x => x.ReportsQuestions).Include(x => x.SurveysReports)
            .FirstOrDefaultAsync(x => x.ReportId == reportId, ct) ?? throw new NotFoundException("Report", reportId);
        if (report.ReportTypeId != typeId)
            throw new BusinessRuleException("PLN-171", "نوع التقرير لا يسمح بهذا التعديل / This report type cannot be edited here.");
        // The survey is read-only on the edit pages.
        if (!report.SurveysReports.Any(s => s.SurveyId == surveyId))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["surveyId"] = ["The survey of a report cannot be changed."] });
        return report;
    }

    /// <summary>PLN-174: editing a sum / percentage report always re-activates it.</summary>
    private static void SetHeader(Report report, string name, string nameEn, string? remarks)
    {
        report.ReportName = name.Trim();
        report.ReportNameEn = nameEn.Trim();
        report.Remarks = Blank(remarks);
        report.IsActive = true;
    }

    /// <summary>
    /// Legacy: BE_ReportsQuestion_DeletebyReportId, then BE_ReportsQuestion_Insert per question. Same end state, written as a diff
    /// (rows with the same key are updated rather than deleted and re-inserted) and in the caller's single SaveChanges.
    /// </summary>
    private static void ReplaceQuestions(Report report, IEnumerable<(long QuestionId, bool Second)> wanted)
    {
        var target = wanted.ToDictionary(w => w.QuestionId, w => w.Second);
        foreach (var link in report.ReportsQuestions.Where(l => !target.ContainsKey(l.QuestionId)).ToList()) report.ReportsQuestions.Remove(link);
        foreach (var (questionId, second) in target)
        {
            var link = report.ReportsQuestions.FirstOrDefault(l => l.QuestionId == questionId);
            if (link is null) report.ReportsQuestions.Add(new ReportsQuestion { QuestionId = questionId, IsRequiredQuestion = true, QuestionOrder = second });
            else { link.QuestionOrder = second; link.IsRequiredQuestion = true; }
        }
    }

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();
}
