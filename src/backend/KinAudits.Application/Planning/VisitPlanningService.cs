using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;

namespace KinAudits.Application.Planning;

/// <summary>
/// Port of Visits.aspx (assignment) and VisitReview.aspx with BE_Visit_*, BE_Schedule_Insert, BE_CampaignsVisits_* procedures.
/// Rule ids: docs/business-rules/03 §2.5–2.7 and algorithm §3.1. Bulk actions run in one transaction (D-04).
/// </summary>
public sealed class VisitPlanningService(IAppDbContext db, IClock clock) : IVisitPlanningService
{
    // ================================================================== lookups

    /// <summary>PLN-090: active employees whose user has the Surveyors role.</summary>
    public async Task<IReadOnlyList<LookupItem>> SurveyorsAsync(CancellationToken ct) =>
        await SurveyorsQuery().OrderBy(e => e.EmployeeName).Select(e => new LookupItem(e.EmployeeId, e.EmployeeName, null)).ToListAsync(ct);

    private IQueryable<Employee> SurveyorsQuery()
    {
        var surveyorUsers = from ur in db.Set<IdentityUserRole<string>>()
                            join r in db.Set<ApplicationRole>() on ur.RoleId equals r.Id
                            where r.Name == Roles.Surveyors
                            select ur.UserId;
        return db.Set<Employee>().Where(e => e.IsActive && surveyorUsers.Contains(e.UserSecId));
    }

    /// <summary>Deal → campaign cascade of the planning screen: active campaigns of active deals.</summary>
    public async Task<IReadOnlyList<LookupItem>> CampaignOptionsAsync(long? dealId, CancellationToken ct) =>
        await db.Set<Campaign>().Where(c => c.IsActive && c.Deal.IsActive && (dealId == null || c.DealId == dealId))
            .OrderByDescending(c => c.CampaignId).Select(c => new LookupItem(c.CampaignId, c.CampaignName, c.CampaignNameEn)).ToListAsync(ct);

    // ================================================================== plan of one surveyor

    /// <summary>PLN-091: the surveyor's active visits of the month, grouped by district, each with its campaigns.</summary>
    public async Task<SurveyorPlan> GetPlanAsync(long employeeId, MonthRef month, CancellationToken ct)
    {
        ValidateMonth(month);
        var schedule = await db.Set<Schedule>().AsNoTracking().FirstOrDefaultAsync(s => s.MonthNo == month.Month && s.Year == month.Year, ct);
        if (schedule is null) return new SurveyorPlan(null, false, 0, 0, []);

        var visits = await db.Set<Visit>().AsNoTracking()
            .Where(v => v.EmployeeId == employeeId && v.ScheduleId == schedule.ScheduleId && v.IsActive)
            .Select(v => new
            {
                v.VisitId, v.OutletId, v.Outlet.OutletName, v.Outlet.OutletNameEn, v.VisitFreqNo, v.AssignedDate,
                v.Outlet.DistrictId, v.Outlet.District.DistrictName, v.Outlet.District.DistrictNameEn,
                StatusId = v.VisitDetail!.StatusId ?? SurveyIds.VisitPending,
                StatusName = v.VisitDetail.Status!.StatusName, StatusNameEn = v.VisitDetail.Status.StatusNameEn,
                Campaigns = v.CampaignsVisits.Select(c => new LookupItem(c.CampaignId, c.Campaign.CampaignName, c.Campaign.CampaignNameEn)).ToList(),
            }).ToListAsync(ct);

        var districts = visits.GroupBy(v => (v.DistrictId, v.DistrictName, v.DistrictNameEn)).OrderBy(g => g.Key.DistrictName)
            .Select(g => new PlanDistrict(g.Key.DistrictId, g.Key.DistrictName, g.Key.DistrictNameEn,
                g.OrderBy(v => v.OutletName).ThenBy(v => v.VisitFreqNo)
                 .Select(v => new PlanVisit(v.VisitId, v.OutletId, v.OutletName, v.OutletNameEn, v.VisitFreqNo, v.StatusId, v.StatusName ?? "",
                     v.StatusNameEn, v.AssignedDate, v.Campaigns)).ToList())).ToList();
        return new SurveyorPlan(schedule.ScheduleId, schedule.IsActive, visits.Count, visits.Count(v => v.StatusId == SurveyIds.VisitCompleted), districts);
    }

    /// <summary>PLN-092/093: active outlets of a district; "assigned" when any active visit exists for the outlet in that month.</summary>
    public async Task<IReadOnlyList<OutletDistrict>> SearchOutletsAsync(OutletSearch s, CancellationToken ct)
    {
        ValidateMonth(new MonthRef(s.Year, s.Month));
        var scheduleId = await db.Set<Schedule>().Where(x => x.MonthNo == s.Month && x.Year == s.Year).Select(x => (long?)x.ScheduleId).FirstOrDefaultAsync(ct);

        var q = db.Set<Outlet>().AsNoTracking().Where(o => o.IsActive && o.DistrictId == s.DistrictId);
        if (s.OutletTypeId is { } t) q = q.Where(o => o.OutletTypeId == t);
        if (s.ChainId is { } c) q = q.Where(o => o.ChainId == c);
        if (!string.IsNullOrWhiteSpace(s.Name))
        {
            var n = s.Name.Trim();
            var en = TextSearch.FitsVarchar(n);
            q = q.Where(o => o.OutletName.Contains(n) || (en && o.OutletNameEn != null && o.OutletNameEn.Contains(n)));
        }
        var rows = await q.OrderBy(o => o.OutletName).Select(o => new
        {
            o.DistrictId, o.District.DistrictName, o.District.DistrictNameEn,
            Outlet = new PlanOutlet(o.OutletId, o.OutletName, o.OutletNameEn, o.OutletAddress, o.OutletType!.OutletTypeName, o.Chain != null ? o.Chain.ChainName : null,
                scheduleId != null && o.Visits.Any(v => v.ScheduleId == scheduleId && v.IsActive)),
        }).ToListAsync(ct);

        return rows.GroupBy(r => (r.DistrictId, r.DistrictName, r.DistrictNameEn))
            .Select(g => new OutletDistrict(g.Key.DistrictId, g.Key.DistrictName, g.Key.DistrictNameEn, g.Count(x => x.Outlet.Assigned), g.Select(x => x.Outlet).ToList()))
            .ToList();
    }

    // ================================================================== assignment (§3.1)

    public async Task<BulkResult> AssignAsync(AssignRequest r, CancellationToken ct)
    {
        var month = new MonthRef(r.Year, r.Month);
        ValidateMonth(month);
        EnsureNotPast(month, "month");                                            // PLN-094 / D-10 (server-side now)
        await EnsureSurveyorAsync(r.EmployeeId, ct);
        if (!await db.Set<Campaign>().AnyAsync(c => c.CampaignId == r.CampaignId && c.IsActive, ct))
            throw Invalid("campaignId", "الحملة مطلوبة / Campaign is required");
        var outletIds = r.OutletIds.Distinct().ToList();
        if (outletIds.Count == 0) throw Invalid("outletIds", "اختر منفذاً واحداً على الأقل / Select at least one outlet");
        var outlets = await db.Set<Outlet>().Where(o => outletIds.Contains(o.OutletId) && o.IsActive).Select(o => new { o.OutletId, o.DistrictId }).ToListAsync(ct);
        var skipped = outletIds.Except(outlets.Select(o => o.OutletId)).ToList();

        await InTransactionAsync(async () =>
        {
            var schedule = await GetOrCreateScheduleAsync(month, ct);               // PLN-082
            foreach (var o in outlets)
            {
                var visit = await NewVisitAsync(r.EmployeeId, schedule.ScheduleId, o.OutletId, ct); // PLN-095/096
                await LinkCampaignAsync(r.CampaignId, visit, o.DistrictId, ct);    // PLN-097
            }
            await db.SaveChangesAsync(ct);
        }, ct);
        return new BulkResult(outlets.Count, skipped, skipped.Count > 0 ? "outlet-inactive" : null);
    }

    /// <summary>PLN-098/099 (+D-12): completed visits are never removed. Visits with answers are deactivated; others deleted; siblings renumbered.</summary>
    public async Task<BulkResult> RemoveAsync(VisitIdsRequest r, CancellationToken ct)
    {
        var ids = r.VisitIds.Distinct().ToList();
        var visits = await db.Set<Visit>().Include(v => v.VisitDetail).Where(v => ids.Contains(v.VisitId) && v.IsActive).ToListAsync(ct);
        var completed = visits.Where(v => v.VisitDetail?.StatusId == SurveyIds.VisitCompleted).Select(v => v.VisitId).ToList();
        var removable = visits.Where(v => !completed.Contains(v.VisitId)).ToList();

        await InTransactionAsync(async () =>
        {
            foreach (var v in removable) await DeleteVisitAsync(v, ct);
            await db.SaveChangesAsync(ct);
        }, ct);
        return new BulkResult(removable.Count, completed, completed.Count > 0 ? "visit-completed" : null);
    }

    /// <summary>PLN-100: only the surveyor changes. Completed visits keep the surveyor who did them.</summary>
    public async Task<BulkResult> ReassignAsync(ReassignRequest r, CancellationToken ct)
    {
        await EnsureSurveyorAsync(r.EmployeeId, ct);
        var visits = await db.Set<Visit>().Include(v => v.VisitDetail).Where(v => r.VisitIds.Contains(v.VisitId) && v.IsActive).ToListAsync(ct);
        var completed = visits.Where(v => v.VisitDetail?.StatusId == SurveyIds.VisitCompleted).Select(v => v.VisitId).ToList();
        foreach (var v in visits.Where(v => !completed.Contains(v.VisitId))) v.EmployeeId = r.EmployeeId;
        await db.SaveChangesAsync(ct);
        return new BulkResult(visits.Count - completed.Count, completed, completed.Count > 0 ? "visit-completed" : null);
    }

    /// <summary>
    /// PLN-101: copies visits to another month for the same surveyor and outlet.
    /// Changes from legacy: the target month cannot be in the past (D-10) and the copy keeps the source visit's campaigns (D-11),
    /// otherwise the copied visit has no survey questions on the phone.
    /// </summary>
    public async Task<BulkResult> CopyAsync(CopyRequest r, CancellationToken ct)
    {
        var month = new MonthRef(r.Year, r.Month);
        ValidateMonth(month);
        EnsureNotPast(month, "month");
        var sources = await db.Set<Visit>().AsNoTracking().Where(v => r.VisitIds.Contains(v.VisitId) && v.IsActive)
            .Select(v => new { v.VisitId, v.EmployeeId, v.OutletId, v.Outlet.DistrictId, Campaigns = v.CampaignsVisits.Select(c => c.CampaignId).ToList() }).ToListAsync(ct);

        await InTransactionAsync(async () =>
        {
            var schedule = await GetOrCreateScheduleAsync(month, ct);
            foreach (var s in sources)
            {
                var visit = await NewVisitAsync(s.EmployeeId, schedule.ScheduleId, s.OutletId, ct);
                foreach (var c in s.Campaigns) await LinkCampaignAsync(c, visit, s.DistrictId, ct);
            }
            await db.SaveChangesAsync(ct);
        }, ct);
        var missing = r.VisitIds.Distinct().Except(sources.Select(x => x.VisitId)).ToList();
        return new BulkResult(sources.Count, missing, missing.Count > 0 ? "visit-inactive" : null);
    }

    /// <summary>PLN-102 add: links visits to a campaign (district added to its scope when missing). Already-linked visits are skipped.</summary>
    public async Task<BulkResult> AddCampaignAsync(VisitCampaignRequest r, CancellationToken ct)
    {
        if (!await db.Set<Campaign>().AnyAsync(c => c.CampaignId == r.CampaignId && c.IsActive, ct))
            throw Invalid("campaignId", "الحملة مطلوبة / Campaign is required");
        var visits = await db.Set<Visit>().Where(v => r.VisitIds.Contains(v.VisitId) && v.IsActive)
            .Select(v => new { Visit = v, v.Outlet.DistrictId, Linked = v.CampaignsVisits.Any(c => c.CampaignId == r.CampaignId) }).ToListAsync(ct);
        var linked = visits.Where(v => v.Linked).Select(v => v.Visit.VisitId).ToList();
        await InTransactionAsync(async () =>
        {
            foreach (var v in visits.Where(v => !v.Linked)) await LinkCampaignAsync(r.CampaignId, v.Visit, v.DistrictId, ct);
            await db.SaveChangesAsync(ct);
        }, ct);
        return new BulkResult(visits.Count - linked.Count, linked, linked.Count > 0 ? "already-linked" : null);
    }

    /// <summary>PLN-102 remove. Completed visits keep their campaigns (their answers feed that campaign's reports).</summary>
    public async Task<BulkResult> RemoveCampaignAsync(VisitCampaignRequest r, CancellationToken ct)
    {
        var links = await db.Set<CampaignsVisit>().Where(c => c.CampaignId == r.CampaignId && r.VisitIds.Contains(c.VisitId))
            .Select(c => new { Link = c, Completed = c.Visit.VisitDetail!.StatusId == SurveyIds.VisitCompleted }).ToListAsync(ct);
        var completed = links.Where(l => l.Completed).Select(l => l.Link.VisitId).ToList();
        db.Set<CampaignsVisit>().RemoveRange(links.Where(l => !l.Completed).Select(l => l.Link));
        await db.SaveChangesAsync(ct);
        return new BulkResult(links.Count - completed.Count, completed, completed.Count > 0 ? "visit-completed" : null);
    }

    // ================================================================== review (§2.7)

    /// <summary>PLN-110..112: active visits linked to at least one campaign; date filters apply to the actual end date.</summary>
    public async Task<PagedResult<VisitReviewRow>> ReviewAsync(VisitReviewQuery f, CancellationToken ct)
    {
        var q = db.Set<Visit>().AsNoTracking().Where(v => v.IsActive && v.CampaignsVisits.Any());
        if (f.StatusId is { } st) q = q.Where(v => v.VisitDetail!.StatusId == st);
        if (f.EmployeeId is { } e) q = q.Where(v => v.EmployeeId == e);
        if (f.DistrictId is { } d) q = q.Where(v => v.Outlet.DistrictId == d);
        else if (f.RegionId is { } rg) q = q.Where(v => v.Outlet.District.RegionId == rg);
        else if (f.CityId is { } c) q = q.Where(v => v.Outlet.District.Region.CityId == c);
        if (f.OutletTypeId is { } t) q = q.Where(v => v.Outlet.OutletTypeId == t);
        if (f.ChainId is { } ch) q = q.Where(v => v.Outlet.ChainId == ch);
        if (f.CampaignId is { } cp) q = q.Where(v => v.CampaignsVisits.Any(x => x.CampaignId == cp));
        else if (f.DealId is { } dl) q = q.Where(v => v.CampaignsVisits.Any(x => x.Campaign.DealId == dl));
        if (!string.IsNullOrWhiteSpace(f.OutletName))
        {
            var n = f.OutletName.Trim();
            var en = TextSearch.FitsVarchar(n);
            q = q.Where(v => v.Outlet.OutletName.Contains(n) || (en && v.Outlet.OutletNameEn != null && v.Outlet.OutletNameEn.Contains(n)));
        }
        if (f.DateFrom is { } from) { var fd = from.ToDateTime(TimeOnly.MinValue); q = q.Where(v => v.VisitDetail!.EndTime >= fd); }
        if (f.DateTo is { } to) { var td = to.AddDays(1).ToDateTime(TimeOnly.MinValue); q = q.Where(v => v.VisitDetail!.EndTime < td); }

        var total = await q.CountAsync(ct);
        var pageSize = Math.Clamp(f.PageSize, 1, 200);
        var page = Math.Max(1, f.Page);
        var items = await ProjectRows(q.OrderByDescending(v => v.VisitDetail!.EndTime).ThenByDescending(v => v.VisitId))
            .Skip((page - 1) * pageSize).Take(pageSize).ToListAsync(ct);
        return new PagedResult<VisitReviewRow>(items, total, page, pageSize);
    }

    private static IQueryable<VisitReviewRow> ProjectRows(IQueryable<Visit> q) => q.Select(v => new VisitReviewRow(
        v.VisitId, v.Employee.EmployeeName, v.Outlet.OutletName, v.Outlet.OutletNameEn,
        v.Outlet.District.Region.City.CityName, v.Outlet.District.Region.RegionName, v.Outlet.District.DistrictName,
        v.Outlet.OutletType!.OutletTypeName, v.Outlet.Chain != null ? v.Outlet.Chain.ChainName : null,
        v.VisitDetail!.StatusId ?? SurveyIds.VisitPending, v.VisitDetail.Status!.StatusName, v.VisitDetail.Status.StatusNameEn,
        v.VisitFreqNo, (int)v.Schedule.Year, (int)v.Schedule.MonthNo, v.VisitDetail.StartTime, v.VisitDetail.EndTime));

    /// <summary>PLN-114: visit details with GPS and every recorded answer.</summary>
    public async Task<VisitDetailView> GetVisitAsync(long visitId, CancellationToken ct)
    {
        var row = await ProjectRows(db.Set<Visit>().AsNoTracking().Where(v => v.VisitId == visitId)).FirstOrDefaultAsync(ct)
                  ?? throw new NotFoundException("Visit", visitId);
        var extra = await db.Set<Visit>().AsNoTracking().Where(v => v.VisitId == visitId).Select(v => new
        {
            v.Outlet.OutletAddress,
            Campaigns = v.CampaignsVisits.Select(c => new LookupItem(c.CampaignId, c.Campaign.CampaignName, c.Campaign.CampaignNameEn)).ToList(),
            v.VisitDetail!.StartLatitude, v.VisitDetail.StartLongitude, v.VisitDetail.EndLatitude, v.VisitDetail.EndLongitude, v.VisitDetail.SurveyorComments,
        }).FirstAsync(ct);

        var answers = new List<VisitAnswer>();
        answers.AddRange(await db.Set<ManufacturersSurvey>().Where(a => a.VisitId == visitId)
            .OrderBy(a => a.SurveyQuestion.Manufacturer.ManufacturerName).ThenBy(a => a.CoolerEntityNo).ThenBy(a => a.SurveyQuestion.QuestionId)
            .Select(a => new VisitAnswer(a.IsCoolerAnswer ? "coolers" : "manufacturers", a.SurveyQuestion.Manufacturer.ManufacturerName, a.SurveyQuestion.Manufacturer.ManufacturerNameEn,
                a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn, a.Answer, a.AnswerEn, a.CoolerEntityNo)).ToListAsync(ct));
        answers.AddRange(await db.Set<BrandsSurvey>().Where(a => a.VisitId == visitId)
            .OrderBy(a => a.SurveyQuestion.Brand.BrandName).ThenBy(a => a.SurveyQuestion.QuestionId)
            .Select(a => new VisitAnswer("brands", a.SurveyQuestion.Brand.BrandName, a.SurveyQuestion.Brand.BrandNameEn,
                a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn, a.Answer, a.AnswerEn, null)).ToListAsync(ct));
        answers.AddRange(await db.Set<ProductsSurvey>().Where(a => a.VisitId == visitId)
            .OrderBy(a => a.SurveyQuestion.Product.ProductName).ThenBy(a => a.SurveyQuestion.QuestionId)
            .Select(a => new VisitAnswer("products", a.SurveyQuestion.Product.ProductName ?? "", a.SurveyQuestion.Product.ProductNameEn,
                a.SurveyQuestion.Question.QuestionShortText, a.SurveyQuestion.Question.QuestionTextEn, a.Answer, a.AnswerEn, null)).ToListAsync(ct));

        return new VisitDetailView(row, extra.OutletAddress, extra.Campaigns, extra.StartLatitude, extra.StartLongitude,
            extra.EndLatitude, extra.EndLongitude, extra.SurveyorComments, answers);
    }

    // ================================================================== building blocks

    /// <summary>PLN-082 + D-13: get-or-create the month; an existing inactive month is refused explicitly instead of returning NULL.</summary>
    private async Task<Schedule> GetOrCreateScheduleAsync(MonthRef m, CancellationToken ct)
    {
        var s = await db.Set<Schedule>().FirstOrDefaultAsync(x => x.MonthNo == m.Month && x.Year == m.Year, ct);
        if (s is null)
        {
            s = new Schedule { MonthNo = m.Month, Year = m.Year, IsActive = true };
            db.Set<Schedule>().Add(s);
            await db.SaveChangesAsync(ct);
        }
        else if (!s.IsActive)
            throw new BusinessRuleException("PLN-082", "هذا الشهر موقوف، قم بتفعيله أولاً / This month's schedule is inactive; activate it first.");
        return s;
    }

    /// <summary>PLN-095/096: visitFreqNo = existing visits of (employee, schedule, outlet) + 1; visitDetails starts pending with 0,0 coordinates.</summary>
    private async Task<Visit> NewVisitAsync(long employeeId, long scheduleId, long outletId, CancellationToken ct)
    {
        var existing = await db.Set<Visit>().CountAsync(v => v.EmployeeId == employeeId && v.ScheduleId == scheduleId && v.OutletId == outletId, ct);
        var visit = new Visit
        {
            EmployeeId = employeeId, ScheduleId = scheduleId, OutletId = outletId, VisitFreqNo = existing + 1,
            AssignedDate = clock.Now, IsActive = true,
            VisitDetail = new VisitDetail { StatusId = SurveyIds.VisitPending, StartLatitude = 0, StartLongitude = 0 },
        };
        db.Set<Visit>().Add(visit);
        await db.SaveChangesAsync(ct);
        return visit;
    }

    /// <summary>BE_CampaignsVisits_Insert: ensure the outlet's district is in the campaign scope, then link (one link per campaign and visit).</summary>
    private async Task LinkCampaignAsync(long campaignId, Visit visit, long districtId, CancellationToken ct)
    {
        if (await db.Set<CampaignsVisit>().AnyAsync(c => c.CampaignId == campaignId && c.VisitId == visit.VisitId, ct)) return;
        var cd = await db.Set<CampaignsDistrict>().FirstOrDefaultAsync(x => x.CampaignId == campaignId && x.DistrictId == districtId, ct);
        if (cd is null)
        {
            cd = new CampaignsDistrict { CampaignId = campaignId, DistrictId = districtId };
            db.Set<CampaignsDistrict>().Add(cd);
            await db.SaveChangesAsync(ct);
        }
        db.Set<CampaignsVisit>().Add(new CampaignsVisit { CampaignId = campaignId, VisitId = visit.VisitId, CampaignDistrictId = cd.CampaignDistrictId, CampaignVisitFreqNo = 1 });
    }

    /// <summary>BE_Visit_Delete: hard delete when no answers exist (details + campaign links go with it), otherwise deactivate; renumber later siblings.</summary>
    private async Task DeleteVisitAsync(Visit v, CancellationToken ct)
    {
        var hasAnswers = await db.Set<ManufacturersSurvey>().AnyAsync(a => a.VisitId == v.VisitId, ct)
                         || await db.Set<BrandsSurvey>().AnyAsync(a => a.VisitId == v.VisitId, ct)
                         || await db.Set<ProductsSurvey>().AnyAsync(a => a.VisitId == v.VisitId, ct);
        if (hasAnswers) v.IsActive = false;
        else
        {
            await db.Set<CampaignsVisit>().Where(c => c.VisitId == v.VisitId).ExecuteDeleteAsync(ct);
            await db.Set<VisitDetail>().Where(d => d.VisitId == v.VisitId).ExecuteDeleteAsync(ct);
            await db.Set<Visit>().Where(x => x.VisitId == v.VisitId).ExecuteDeleteAsync(ct);
            db.Set<Visit>().Entry(v).State = EntityState.Detached;
            if (v.VisitDetail is not null) db.Set<VisitDetail>().Entry(v.VisitDetail).State = EntityState.Detached;
        }
        await db.Set<Visit>()
            .Where(x => x.EmployeeId == v.EmployeeId && x.ScheduleId == v.ScheduleId && x.OutletId == v.OutletId && x.IsActive && x.VisitFreqNo > v.VisitFreqNo)
            .ExecuteUpdateAsync(s => s.SetProperty(x => x.VisitFreqNo, x => x.VisitFreqNo - 1), ct);
    }

    private async Task EnsureSurveyorAsync(long employeeId, CancellationToken ct)
    {
        if (!await SurveyorsQuery().AnyAsync(e => e.EmployeeId == employeeId, ct))
            throw Invalid("employeeId", "المندوب غير صحيح / Select an active surveyor");
    }

    private static void ValidateMonth(MonthRef m)
    {
        if (m.Month is < 1 or > 12 || m.Year is < 2000 or > 2100) throw Invalid("month", "Invalid month.");
    }

    private void EnsureNotPast(MonthRef m, string field)
    {
        var now = clock.Now;
        if (m.Year * 12 + m.Month < now.Year * 12 + now.Month) throw Invalid(field, "لا يمكن اختيار شهر سابق / A past month cannot be used");
    }

    private static RequestValidationException Invalid(string field, string message) => new(new Dictionary<string, string[]> { [field] = [message] });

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
}
