using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Application.Planning;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Reports;

/// <summary>
/// Survey charts as data for the Angular screens. Pilot: the manufacturer yes/no chart, which replaces
/// Manufacturers_YesNo_Chart.rdl and rpt_Manufacture_YesNo_Chart (RPT-114, docs/business-rules/04 catalogue row 37).
/// Back office only, like the legacy customized reports (D-07).
/// </summary>
public sealed class SurveyChartsService(IAppDbContext db) : ISurveyChartsService
{
    public async Task<IReadOnlyList<ChartCampaign>> CampaignsAsync(CancellationToken ct) =>
        await db.Set<Campaign>().AsNoTracking()
            .Where(c => c.IsActive && c.CampaignsVisits.Any(v => v.Visit.VisitDetail != null && v.Visit.VisitDetail.StatusId == SurveyIds.VisitCompleted))
            .OrderByDescending(c => c.CampaignId)
            .Select(c => new ChartCampaign(c.CampaignId, c.CampaignName, c.CampaignNameEn, c.Deal.DealName, c.Deal.DealNameEn))
            .ToListAsync(ct);

    public async Task<ManufacturerYesNoOptions> ManufacturerYesNoOptionsAsync(long campaignId, CancellationToken ct)
    {
        // Yes/no questions (RPT-149: type 2) set up for the campaign's manufacturers, each with the manufacturers it is asked about.
        var links = await db.Set<CampaignsManufacturersQuestion>().AsNoTracking()
            .Where(q => q.CampaignManufacturer.CampaignId == campaignId && q.SurveyQuestion.Question.QuestionTypeId == SurveyIds.TypeYesNo)
            .Select(q => new
            {
                q.SurveyQuestion.Question.QuestionId, q.SurveyQuestion.Question.QuestionText, q.SurveyQuestion.Question.QuestionTextEn,
                q.CampaignManufacturer.ManufacturerId,
            })
            .ToListAsync(ct);
        // A question is often set up for more manufacturers than the surveyors answered for; list per question the manufacturers
        // with answers in the campaign's completed visits, the only ones the chart can show (and the colour slots it keeps).
        var answered = await db.Set<ManufacturersSurvey>().AsNoTracking()
            .Where(s => s.Visit.VisitDetail != null && s.Visit.VisitDetail.StatusId == SurveyIds.VisitCompleted
                        && s.Visit.CampaignsVisits.Any(c => c.CampaignId == campaignId)
                        && s.SurveyQuestion.Question.QuestionTypeId == SurveyIds.TypeYesNo
                        && s.SurveyQuestion.CampaignsManufacturersQuestions.Any(q => q.CampaignManufacturer.CampaignId == campaignId))
            .Select(s => new { s.SurveyQuestion.QuestionId, s.SurveyQuestion.ManufacturerId })
            .Distinct()
            .ToListAsync(ct);
        var questions = links
            .GroupBy(l => (l.QuestionId, l.QuestionText, l.QuestionTextEn))
            .OrderBy(g => g.Key.QuestionTextEn)
            .Select(g => new YesNoQuestion(g.Key.QuestionId, g.Key.QuestionText, g.Key.QuestionTextEn,
                answered.Where(a => a.QuestionId == g.Key.QuestionId).Select(a => a.ManufacturerId).ToList()))
            .ToList();
        var asked = answered.Select(a => a.ManufacturerId).Distinct().ToList();
        var manufacturers = await db.Set<CampaignsManufacturer>().AsNoTracking()
            .Where(m => m.CampaignId == campaignId && asked.Contains(m.ManufacturerId))
            .OrderBy(m => m.Manufacturer.ManufacturerNameEn)
            .Select(m => new LookupItem(m.ManufacturerId, m.Manufacturer.ManufacturerName, m.Manufacturer.ManufacturerNameEn))
            .ToListAsync(ct);
        var months = await db.Set<Schedule>().AsNoTracking()
            .Where(s => s.Visits.Any(v => v.VisitDetail != null && v.VisitDetail.StatusId == SurveyIds.VisitCompleted
                                          && v.CampaignsVisits.Any(c => c.CampaignId == campaignId)))
            .OrderByDescending(s => s.Year).ThenByDescending(s => s.MonthNo)
            .Select(s => new ReportMonth(s.ScheduleId, (int)s.Year, (int)s.MonthNo, s.MonthNoNavigation.MonthName, s.MonthNoNavigation.MonthNameEn))
            .ToListAsync(ct);
        return new ManufacturerYesNoOptions(questions, manufacturers, months);
    }

    public async Task<ManufacturerYesNoChart> ManufacturerYesNoAsync(ManufacturerYesNoQuery f, CancellationToken ct)
    {
        var campaignId = f.CampaignId ?? throw Invalid("campaignId", "Choose a campaign.");
        var questionId = f.QuestionId ?? throw Invalid("questionId", "Choose a question.");
        if (f.FromScheduleId is null) throw Invalid("fromScheduleId", "Choose the first month.");
        if (f.ToScheduleId is null) throw Invalid("toScheduleId", "Choose the last month.");

        var question = await db.Set<Question>().AsNoTracking().Where(q => q.QuestionId == questionId)
            .Select(q => new { q.QuestionText, q.QuestionTextEn, q.QuestionTypeId }).FirstOrDefaultAsync(ct)
            ?? throw Invalid("questionId", "Unknown question.");
        if (question.QuestionTypeId != SurveyIds.TypeYesNo) throw Invalid("questionId", "Choose a yes/no question.");

        // The legacy procedure compared schedule ids, which assumes ids grow with time (RPT-146); compare the months instead.
        var ends = await db.Set<Schedule>().AsNoTracking().Where(s => s.ScheduleId == f.FromScheduleId || s.ScheduleId == f.ToScheduleId)
            .Select(s => new { s.ScheduleId, Key = s.Year * 100 + s.MonthNo }).ToListAsync(ct);
        var fromKey = ends.FirstOrDefault(m => m.ScheduleId == f.FromScheduleId)?.Key ?? throw Invalid("fromScheduleId", "Unknown month.");
        var toKey = ends.FirstOrDefault(m => m.ScheduleId == f.ToScheduleId)?.Key ?? throw Invalid("toScheduleId", "Unknown month.");
        if (fromKey > toKey) throw Invalid("toScheduleId", "The last month is before the first month.");

        // Completed visits of the campaign in the range and place: the population both numbers count.
        // fix D-22: the legacy numerator counted answers from visits of any campaign (campaignsManufacturers was cross-joined);
        // both numbers now count the selected campaign's visits only.
        var visits = db.Set<Visit>().AsNoTracking().Where(v =>
            v.VisitDetail != null && v.VisitDetail.StatusId == SurveyIds.VisitCompleted
            && v.CampaignsVisits.Any(c => c.CampaignId == campaignId)
            && v.Schedule.Year * 100 + v.Schedule.MonthNo >= fromKey && v.Schedule.Year * 100 + v.Schedule.MonthNo <= toKey);
        if (f.DistrictId is { } d) visits = visits.Where(v => v.Outlet.DistrictId == d);
        if (f.RegionId is { } r) visits = visits.Where(v => v.Outlet.District.RegionId == r);
        if (f.CityId is { } c) visits = visits.Where(v => v.Outlet.District.Region.CityId == c);
        if (f.OutletTypeId is { } t) visits = visits.Where(v => v.Outlet.OutletTypeId == t);
        visits = f.ChainId switch
        {
            null or ChainFilter.All => visits,
            ChainFilter.AnyChain => visits.Where(v => v.Outlet.ChainId != null),
            ChainFilter.NoChain => visits.Where(v => v.Outlet.ChainId == null),
            var chain => visits.Where(v => v.Outlet.ChainId == chain),
        };

        // Denominator (legacy OutletCount): completed campaign visits per month, whatever they answered.
        var months = await visits
            .GroupBy(v => new { v.ScheduleId, v.Schedule.Year, v.Schedule.MonthNo, v.Schedule.MonthNoNavigation.MonthName, v.Schedule.MonthNoNavigation.MonthNameEn })
            .Select(g => new YesNoChartMonth(g.Key.ScheduleId, (int)g.Key.Year, (int)g.Key.MonthNo, g.Key.MonthName, g.Key.MonthNameEn, g.Count()))
            .ToListAsync(ct);

        // Numerator (legacy SUM(answer), one per visit): visits whose answer for the manufacturer's question matched.
        // Only questions the campaign's survey asks for that manufacturer count (campaignsManufacturersQuestions): visits also
        // hold answers for manufacturers and questions outside the campaign's set-up, which the legacy join left out too.
        var answer = f.Yes ? SurveyIds.YesAr : SurveyIds.NoAr;
        var answers = visits.SelectMany(v => v.ManufacturersSurveys)
            .Where(s => s.SurveyQuestion.QuestionId == questionId && s.Answer == answer
                        && s.SurveyQuestion.CampaignsManufacturersQuestions.Any(q => q.CampaignManufacturer.CampaignId == campaignId));
        if (f.ManufacturerIds is { Count: > 0 } ids) answers = answers.Where(s => ids.Contains(s.SurveyQuestion.ManufacturerId));
        var cells = await answers
            .Select(s => new { s.Visit.ScheduleId, s.SurveyQuestion.ManufacturerId, s.VisitId })
            .Distinct()
            .GroupBy(x => new { x.ScheduleId, x.ManufacturerId })
            .Select(g => new YesNoChartCell(g.Key.ScheduleId, g.Key.ManufacturerId, g.Count()))
            .ToListAsync(ct);

        var totals = cells.GroupBy(x => x.ManufacturerId).ToDictionary(g => g.Key, g => g.Sum(x => x.Visits));
        var manufacturers = (await db.Set<Manufacturer>().AsNoTracking().Where(m => totals.Keys.Contains(m.ManufacturerId))
                .Select(m => new LookupItem(m.ManufacturerId, m.ManufacturerName, m.ManufacturerNameEn)).ToListAsync(ct))
            .OrderByDescending(m => totals[m.Id]).ThenBy(m => m.NameEn ?? m.Name).ToList();

        return new ManufacturerYesNoChart(question.QuestionText, question.QuestionTextEn,
            months.OrderBy(m => m.Year).ThenBy(m => m.Month).ToList(), manufacturers,
            cells.OrderBy(x => x.ScheduleId).ThenBy(x => x.ManufacturerId).ToList());
    }

    private static RequestValidationException Invalid(string field, string message) =>
        new(new Dictionary<string, string[]> { [field] = [message] });
}
