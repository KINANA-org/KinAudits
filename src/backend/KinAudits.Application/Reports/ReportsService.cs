using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Application.Planning;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Reports;

/// <summary>
/// Back-office operational reports that need no report server (docs/business-rules 04, RPT-118/119):
/// surveyors follow-up and the visits log. Both are limited to back-office users, which the legacy
/// portal only did by hiding the menu items (D-07).
/// </summary>
public sealed class ReportsService(IAppDbContext db, IVisitPlanningService visits) : IReportsService
{
    /// <summary>The visits log reads each visit's answers, so one export is capped.</summary>
    public const int VisitLogLimit = 500;

    public async Task<IReadOnlyList<ReportMonth>> SchedulesAsync(CancellationToken ct) =>
        await db.Set<Schedule>().AsNoTracking().Where(s => s.Visits.Any())
            .OrderByDescending(s => s.Year).ThenByDescending(s => s.MonthNo)
            .Select(s => new ReportMonth(s.ScheduleId, (int)s.Year, (int)s.MonthNo, s.MonthNoNavigation.MonthName, s.MonthNoNavigation.MonthNameEn))
            .ToListAsync(ct);

    public async Task<FollowUpResult> FollowUpAsync(FollowUpQuery f, CancellationToken ct)
    {
        if (f.FromScheduleId is null) throw Invalid("fromScheduleId", "Choose the first month.");
        if (f.ToScheduleId is null) throw Invalid("toScheduleId", "Choose the last month.");
        var months = await db.Set<Schedule>().AsNoTracking().Where(s => s.ScheduleId == f.FromScheduleId || s.ScheduleId == f.ToScheduleId)
            .Select(s => new { s.ScheduleId, Key = s.Year * 100 + s.MonthNo }).ToListAsync(ct);
        var fromKey = months.FirstOrDefault(m => m.ScheduleId == f.FromScheduleId)?.Key ?? throw Invalid("fromScheduleId", "Unknown month.");
        var toKey = months.FirstOrDefault(m => m.ScheduleId == f.ToScheduleId)?.Key ?? throw Invalid("toScheduleId", "Unknown month.");
        // The legacy procedure compared schedule ids, which assumes ids grow with time (RPT-146); compare the months instead.
        if (fromKey > toKey) throw Invalid("toScheduleId", "The last month is before the first month.");

        var q = db.Set<Visit>().AsNoTracking()
            .Where(v => v.IsActive && v.CampaignsVisits.Any() && v.Schedule.Year * 100 + v.Schedule.MonthNo >= fromKey
                        && v.Schedule.Year * 100 + v.Schedule.MonthNo <= toKey);
        if (f.CampaignId is { } c) q = q.Where(v => v.CampaignsVisits.Any(x => x.CampaignId == c));
        else if (f.DealId is { } d) q = q.Where(v => v.CampaignsVisits.Any(x => x.Campaign.DealId == d));
        if (f.EmployeeId is { } e) q = q.Where(v => v.EmployeeId == e);

        var cells = await q
            .GroupBy(v => new { v.EmployeeId, v.Employee.EmployeeName, v.ScheduleId, v.Schedule.Year, v.Schedule.MonthNo })
            .Select(g => new
            {
                g.Key.EmployeeId, g.Key.EmployeeName, g.Key.ScheduleId, g.Key.Year, g.Key.MonthNo,
                Done = g.Count(v => v.VisitDetail != null && v.VisitDetail.StatusId == SurveyIds.VisitCompleted),
                Total = g.Count(),
            }).ToListAsync(ct);

        var rows = cells.GroupBy(x => new { x.EmployeeId, x.EmployeeName })
            .Select(g => new FollowUpRow(g.Key.EmployeeId, g.Key.EmployeeName, g.Sum(x => x.Done), g.Sum(x => x.Total - x.Done),
                g.OrderBy(x => x.Year).ThenBy(x => x.MonthNo)
                    .Select(x => new FollowUpMonth(x.ScheduleId, (int)x.Year, (int)x.MonthNo, x.Done, x.Total - x.Done)).ToList()))
            .OrderBy(r => r.EmployeeName).ToList();
        return new FollowUpResult(rows, rows.Sum(r => r.Done), rows.Sum(r => r.NotDone));
    }

    public async Task<VisitLog> VisitLogAsync(VisitReviewQuery f, CancellationToken ct)
    {
        // RPT-118: completed visits only, newest first, with the same filters as visit review.
        var filter = f with { StatusId = SurveyIds.VisitCompleted, PageSize = 200 };
        var rows = new List<VisitReviewRow>();
        var total = 0;
        for (var page = 1; rows.Count < VisitLogLimit; page++)
        {
            var result = await visits.ReviewAsync(filter with { Page = page }, ct);
            total = result.Total;
            rows.AddRange(result.Items);
            if (result.Items.Count < filter.PageSize) break;
        }
        if (rows.Count > VisitLogLimit) rows.RemoveRange(VisitLogLimit, rows.Count - VisitLogLimit);

        // Answers, addresses and campaigns for every visit in a few set-based queries (same content and order as visit review's detail).
        var ids = rows.Select(r => r.VisitId).ToList();
        var extra = (await db.Set<Visit>().AsNoTracking().Where(v => ids.Contains(v.VisitId))
                .Select(v => new { v.VisitId, v.Outlet.OutletAddress, Campaigns = v.CampaignsVisits.Select(c => c.Campaign.CampaignNameEn ?? c.Campaign.CampaignName).ToList() })
                .ToListAsync(ct))
            .ToDictionary(x => x.VisitId);

        var answers = new List<(long VisitId, VisitAnswer Answer)>();
        answers.AddRange((await db.Set<ManufacturersSurvey>().AsNoTracking().Where(a => ids.Contains(a.VisitId))
                .OrderBy(a => a.SurveyQuestion.Manufacturer.ManufacturerName).ThenBy(a => a.CoolerEntityNo).ThenBy(a => a.SurveyQuestion.QuestionId)
                .Select(a => new { a.VisitId, Answer = new VisitAnswer(a.IsCoolerAnswer ? "coolers" : "manufacturers", a.SurveyQuestion.Manufacturer.ManufacturerName,
                    a.SurveyQuestion.Manufacturer.ManufacturerNameEn, a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn,
                    a.Answer, a.AnswerEn, a.CoolerEntityNo) }).ToListAsync(ct))
            .Select(x => (x.VisitId, x.Answer)));
        answers.AddRange((await db.Set<BrandsSurvey>().AsNoTracking().Where(a => ids.Contains(a.VisitId))
                .OrderBy(a => a.SurveyQuestion.Brand.BrandName).ThenBy(a => a.SurveyQuestion.QuestionId)
                .Select(a => new { a.VisitId, Answer = new VisitAnswer("brands", a.SurveyQuestion.Brand.BrandName, a.SurveyQuestion.Brand.BrandNameEn,
                    a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn, a.Answer, a.AnswerEn, null) }).ToListAsync(ct))
            .Select(x => (x.VisitId, x.Answer)));
        answers.AddRange((await db.Set<ProductsSurvey>().AsNoTracking().Where(a => ids.Contains(a.VisitId))
                .OrderBy(a => a.SurveyQuestion.Product.ProductName).ThenBy(a => a.SurveyQuestion.QuestionId)
                .Select(a => new { a.VisitId, Answer = new VisitAnswer("products", a.SurveyQuestion.Product.ProductName ?? "", a.SurveyQuestion.Product.ProductNameEn,
                    a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn, a.Answer, a.AnswerEn, null) }).ToListAsync(ct))
            .Select(x => (x.VisitId, x.Answer)));
        var byVisit = answers.ToLookup(a => a.VisitId, a => a.Answer);

        var entries = rows.Select(r => new VisitLogEntry(r, extra.GetValueOrDefault(r.VisitId)?.OutletAddress,
            string.Join(", ", extra.GetValueOrDefault(r.VisitId)?.Campaigns ?? []), byVisit[r.VisitId].ToList())).ToList();
        return new VisitLog(entries, total, total > entries.Count);
    }

    private static RequestValidationException Invalid(string field, string message) =>
        new(new Dictionary<string, string[]> { [field] = [message] });
}
