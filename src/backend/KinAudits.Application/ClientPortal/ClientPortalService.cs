using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;

namespace KinAudits.Application.ClientPortal;

/// <summary>
/// Client portal: overview dashboard and Ready-Made executions (legacy ClientSite/*, docs/business-rules 04 §2.1–2.3).
/// Admins see every customer (RPT-008). A client sees only campaigns, deals and executions of its own customer,
/// checked on the server for every call, including an execution opened by id (D-01, D-02, D-05, D-06).
/// </summary>
public sealed class ClientPortalService(IAppDbContext db, ICurrentUser user, IClock clock) : IClientPortalService
{
    public const long ExecutionCompleted = 23; // RPT-041

    private sealed record Scope(bool IsAdmin, long? CustomerId);

    public async Task<PortalContext> ContextAsync(CancellationToken ct)
    {
        var scope = await ScopeAsync(ct);
        if (scope.IsAdmin) return new PortalContext(true, null, null, null, user.UserName);
        var customer = await db.Set<Customer>().Where(c => c.CustomerId == scope.CustomerId)
            .Select(c => new { c.CustomerName, c.CustomerNameEn }).FirstAsync(ct);
        return new PortalContext(false, scope.CustomerId, customer.CustomerName, customer.CustomerNameEn, user.UserName);
    }

    public async Task<DashboardOptions> DashboardOptionsAsync(CancellationToken ct)
    {
        var scope = await ScopeAsync(ct);
        var campaigns = CampaignsOf(scope);
        // RPT-021: 1 January of this year .. last day of this month.
        var today = DateOnly.FromDateTime(clock.Now);
        var to = new DateOnly(today.Year, today.Month, DateTime.DaysInMonth(today.Year, today.Month));
        return await OptionsAsync(campaigns, new DateOnly(today.Year, 1, 1), to, ct);
    }

    public async Task<PivotResult> PivotAsync(PivotRequest r, CancellationToken ct)
    {
        if (!DashboardReports.All.Contains(r.ReportId)) throw Invalid("reportId", "Unknown report.");
        if (r.Location == LocationMode.City && r.CityId is null) throw Invalid("cityId", "Choose a city.");
        if (r.From is { } f && r.To is { } t && f > t) throw Invalid("to", "The end date is before the start date.");

        var scope = await ScopeAsync(ct);
        IReadOnlyCollection<long>? campaignIds;
        if (r.ExecutionId is { } executionId)
            campaignIds = [(await ExecutionForUserAsync(executionId, scope, ct)).CampaignId]; // RPT-049, scoped to one campaign
        else
            campaignIds = scope.IsAdmin ? null : await CampaignsOf(scope).ToListAsync(ct);

        var query = new PivotQuery(campaignIds, r.Location, r.CityId,
            r.From?.ToDateTime(TimeOnly.MinValue), r.To?.AddDays(1).ToDateTime(TimeOnly.MinValue),
            r.CategoryId, r.PackUseId, r.Doors, r.Calculation);
        var engine = new DashboardPivotEngine(db);

        if (r.ReportId == DashboardReports.Coolers)
        {
            if (string.IsNullOrWhiteSpace(r.Doors)) throw Invalid("doors", "Choose the number of doors.");
            return await engine.CoolersAsync(query, ct);
        }

        // RPT-028: the report's questions in order; the TopShop grid uses the first one.
        var questionIds = await db.Set<ReportsQuestion>().Where(rq => rq.ReportId == r.ReportId)
            .OrderBy(rq => rq.QuestionOrder).ThenBy(rq => rq.QuestionId).Select(rq => rq.QuestionId).ToListAsync(ct);
        if (questionIds.Count == 0) return new PivotResult(r.ReportId == DashboardReports.Availability ? "availability" : "topshop", "percent", null, [], []);

        return r.ReportId == DashboardReports.Availability
            ? await engine.AvailabilityAsync(query, questionIds, ct)
            : await engine.TopShopAsync(query, questionIds[0], ct);
    }

    public async Task<IReadOnlyList<NamedOption>> DealsAsync(CancellationToken ct)
    {
        var scope = await ScopeAsync(ct);
        return await db.Set<Deal>().Where(d => scope.IsAdmin || d.CustomerId == scope.CustomerId)
            .OrderByDescending(d => d.DealId)
            .Select(d => new NamedOption(d.DealId, d.DealName, d.DealNameEn)).ToListAsync(ct);
    }

    public async Task<IReadOnlyList<ExecutionCard>> ExecutionsAsync(long? dealId, CancellationToken ct)
    {
        var scope = await ScopeAsync(ct);
        var ids = await db.Set<Execution>()
            .Where(e => e.StatusId == ExecutionCompleted && (dealId == null || e.Campaign.DealId == dealId)
                        && (scope.IsAdmin || e.Campaign.Deal.CustomerId == scope.CustomerId))
            .OrderByDescending(e => e.ExecutionEndTime).Select(e => e.ExecutionId).ToListAsync(ct);
        var cards = new List<ExecutionCard>(ids.Count);
        foreach (var id in ids) cards.Add(await CardAsync(id, ct));
        return cards;
    }

    public async Task<ExecutionOverview> ExecutionAsync(long executionId, CancellationToken ct)
    {
        var scope = await ScopeAsync(ct);
        var execution = await ExecutionForUserAsync(executionId, scope, ct);
        var card = await CardAsync(executionId, ct);
        // RPT-049/050: cities and categories of the execution's campaign; dates default to the execution window.
        var options = await OptionsAsync(db.Set<Campaign>().Where(c => c.CampaignId == execution.CampaignId).Select(c => c.CampaignId),
            DateOnly.FromDateTime(card.Start), DateOnly.FromDateTime(card.End), ct);
        return new ExecutionOverview(card, options);
    }

    // ---------------------------------------------------------------------------------------------

    private async Task<Scope> ScopeAsync(CancellationToken ct)
    {
        if (user.IsInRole(Roles.Admins)) return new Scope(true, null);
        if (user.IsInRole(Roles.Client) && await user.GetCustomerIdAsync(ct) is { } customerId) return new Scope(false, customerId);
        throw new ForbiddenException("This account is not linked to a customer.");
    }

    /// <summary>RPT-009: the campaigns of the user's customer; every campaign for admins.</summary>
    private IQueryable<long> CampaignsOf(Scope scope) =>
        db.Set<Campaign>().Where(c => scope.IsAdmin || c.Deal.CustomerId == scope.CustomerId).Select(c => c.CampaignId);

    private async Task<DashboardOptions> OptionsAsync(IQueryable<long> campaigns, DateOnly from, DateOnly to, CancellationToken ct)
    {
        // RPT-012: cities of the campaigns' districts.
        var cities = await db.Set<CampaignsDistrict>().Where(cd => campaigns.Contains(cd.CampaignId))
            .Select(cd => new { cd.District.Region.City.CityId, cd.District.Region.City.CityName, cd.District.Region.City.CityNameEn })
            .Distinct().OrderBy(c => c.CityNameEn).ToListAsync(ct);
        // RPT-013: categories of the campaigns' products.
        var categories = await db.Set<CampaignsProduct>().Where(cp => campaigns.Contains(cp.CampaignId))
            .Select(cp => new { cp.Product.Category.CategoryId, cp.Product.Category.CategoryName, cp.Product.Category.CategoryNameEn })
            .Distinct().OrderBy(c => c.CategoryNameEn).ToListAsync(ct);
        // RPT-025: door choices; the value is the English text, compared with the answer.
        var doors = await db.Set<Choice>().Where(c => c.ChoiceListId == DashboardReports.DoorsChoiceListId)
            .OrderBy(c => c.ChoiceOrder).Select(c => new { c.ChoiceText, c.ChoiceTextEn }).ToListAsync(ct);

        return new DashboardOptions(DashboardReports.All,
            cities.Select(c => new NamedOption(c.CityId, c.CityName, c.CityNameEn)).ToList(),
            categories.Select(c => new NamedOption(c.CategoryId, c.CategoryName, c.CategoryNameEn)).ToList(),
            doors.Select(d => new DoorOption(d.ChoiceTextEn, int.TryParse(d.ChoiceText, out var n) ? n : 0)).ToList(),
            from, to);
    }

    /// <summary>D-01: an execution is visible only to admins and to users of the customer that owns its campaign.</summary>
    private async Task<Execution> ExecutionForUserAsync(long executionId, Scope scope, CancellationToken ct)
    {
        var execution = await db.Set<Execution>().AsNoTracking()
            .Where(e => e.ExecutionId == executionId && e.StatusId == ExecutionCompleted
                        && (scope.IsAdmin || e.Campaign.Deal.CustomerId == scope.CustomerId))
            .FirstOrDefaultAsync(ct);
        return execution ?? throw new NotFoundException("Execution", executionId);
    }

    private async Task<ExecutionCard> CardAsync(long executionId, CancellationToken ct)
    {
        var e = await db.Set<Execution>().AsNoTracking().Where(x => x.ExecutionId == executionId)
            .Select(x => new
            {
                x.ExecutionId, x.Campaign.DealId, x.Campaign.CampaignName, x.Campaign.CampaignNameEn, x.ExecutionName, x.ExecutionNameEn,
                x.IntervalTypeId, x.FromDate, x.ToDate, x.ExecutionEndTime, x.CampaignId,
                PeriodFrom = x.FromPeriod != null ? (DateTime?)x.FromPeriod.FromDate : null,
                PeriodTo = x.ToPeriod != null ? (DateTime?)x.ToPeriod.ToDate : null,
                FromYear = x.FromSchedule != null ? (long?)x.FromSchedule.Year : null,
                FromMonth = x.FromSchedule != null ? (long?)x.FromSchedule.MonthNo : null,
                ToYear = x.ToSchedule != null ? (long?)x.ToSchedule.Year : null,
                ToMonth = x.ToSchedule != null ? (long?)x.ToSchedule.MonthNo : null,
            }).FirstAsync(ct);

        // RPT-046 (v_ExecutionDetails): the execution window; the end is the last second of the last day.
        (DateTime start, DateTime endDay) = e.IntervalTypeId switch
        {
            1 => (e.PeriodFrom ?? DateTime.MinValue, (e.PeriodTo ?? DateTime.MinValue).Date),
            2 => (new DateTime((int)(e.FromYear ?? 1), (int)(e.FromMonth ?? 1), 1),
                  new DateTime((int)(e.ToYear ?? 1), (int)(e.ToMonth ?? 1), 1).AddMonths(1).AddDays(-1)),
            _ => ((e.FromDate ?? DateOnly.MinValue).ToDateTime(TimeOnly.MinValue), (e.ToDate ?? DateOnly.MinValue).ToDateTime(TimeOnly.MinValue)),
        };
        var end = endDay.AddDays(1).AddSeconds(-1);

        // RPT-047 counters: geography and outlets with completed visits of the campaign in the window.
        var locations = await (from cd in db.Set<CampaignsDistrict>()
                               join cv in db.Set<CampaignsVisit>() on cd.CampaignDistrictId equals cv.CampaignDistrictId
                               join vd in db.Set<VisitDetail>() on cv.VisitId equals vd.VisitId
                               where cd.CampaignId == e.CampaignId && vd.StatusId == SurveyIds.VisitCompleted
                                     && vd.EndTime >= start && vd.EndTime <= end
                               select new { cd.DistrictId, cd.District.RegionId, cd.District.Region.CityId }).Distinct().ToListAsync(ct);
        var outlets = await (from cv in db.Set<CampaignsVisit>()
                             join vd in db.Set<VisitDetail>() on cv.VisitId equals vd.VisitId
                             where cv.CampaignId == e.CampaignId && vd.StatusId == SurveyIds.VisitCompleted
                                   && vd.EndTime >= start && vd.EndTime <= end
                             select cv.Visit.OutletId).Distinct().CountAsync(ct);

        // RPT-043: one report = one instance per export format (D-18: no division by zero).
        var instances = await db.Set<ExecutionReportsInstance>().CountAsync(i => i.ExecutionId == executionId, ct);
        var formats = await db.Set<ExecutionReportsInstance>().Where(i => i.ExecutionId == executionId)
            .Select(i => i.ExportFormatId).Distinct().CountAsync(ct);

        return new ExecutionCard(e.ExecutionId, e.DealId, e.CampaignName, e.CampaignNameEn,
            Subtitle(e.ExecutionName), Subtitle(e.ExecutionNameEn), e.IntervalTypeId, start, end, e.ExecutionEndTime,
            locations.Select(l => l.CityId).Distinct().Count(), locations.Select(l => l.RegionId).Distinct().Count(),
            locations.Select(l => l.DistrictId).Distinct().Count(), outlets, formats == 0 ? 0 : instances / formats);
    }

    /// <summary>RPT-042: "From Date 01-06-2017 To Date 30-06-2017" → "01-06-2017 - 30-06-2017".</summary>
    private static string Subtitle(string name) =>
        System.Text.RegularExpressions.Regex.Replace(
            name.Replace("Month", "").Replace("Date", "").Replace("From", "").Replace("To", "-"), @"\s+", " ").Trim();

    private static RequestValidationException Invalid(string field, string message) =>
        new(new Dictionary<string, string[]> { [field] = [message] });
}
