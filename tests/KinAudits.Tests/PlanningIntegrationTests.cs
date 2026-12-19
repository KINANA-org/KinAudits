using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Application.Planning;
using KinAudits.Domain.Entities;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>Planning module against the restored legacy sandbox: review parity with BE_Visit_Review, and a full wizard + assignment cycle that cleans up.</summary>
public sealed class PlanningIntegrationTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private static KinAuditsDbContext NewContext() => new(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    private sealed class Clock : IClock
    {
        public DateTime UtcNow => DateTime.UtcNow;
        public DateTime Now => DateTime.Now;
    }

    // ------------------------------------------------------------------ review parity

    public static TheoryData<string, long?, long?, long?, string?> ReviewFilters => new()
    {
        { "all", null, null, null, null },
        { "completed", 3, null, null, null },
        { "pending", 1, null, null, null },
        { "employee 6", null, 6, null, null },
        { "campaign 75", null, null, 75, null },
        { "name", null, null, null, "ال" },
    };

    [Theory]
    [MemberData(nameof(ReviewFilters))]
    public async Task Review_matches_BE_Visit_Review(string label, long? status, long? employee, long? campaign, string? name)
    {
        if (!await CanConnectAsync()) return;
        var legacy = new HashSet<long>();
        await using (var cn = new SqlConnection(Cs))
        {
            await cn.OpenAsync();
            await using var cmd = new SqlCommand("BE_Visit_Review", cn) { CommandType = System.Data.CommandType.StoredProcedure };
            cmd.Parameters.AddWithValue("@StatusId", status ?? -1);
            cmd.Parameters.AddWithValue("@employeeId", employee ?? -1);
            cmd.Parameters.AddWithValue("@campaignId", campaign ?? -1);
            cmd.Parameters.AddWithValue("@outletName", (object?)name ?? DBNull.Value);
            await using var rd = await cmd.ExecuteReaderAsync();
            while (await rd.ReadAsync()) legacy.Add(rd.GetInt64(rd.GetOrdinal("visitId")));
        }

        await using var db = NewContext();
        var svc = new VisitPlanningService(db, new Clock());
        var mine = new HashSet<long>();
        for (var page = 1; ; page++)
        {
            var r = await svc.ReviewAsync(new VisitReviewQuery(page, 200, status, employee, CampaignId: campaign, OutletName: name), CancellationToken.None);
            foreach (var row in r.Items) mine.Add(row.VisitId);
            if (page * 200 >= r.Total) break;
        }
        output.WriteLine($"{label}: legacy {legacy.Count}, new {mine.Count}");
        Assert.True(legacy.SetEquals(mine), $"{label}: legacy-only {string.Join(",", legacy.Except(mine).Take(10))}; new-only {string.Join(",", mine.Except(legacy).Take(10))}");
    }

    [Fact]
    public async Task Visit_detail_lists_answers_of_a_completed_visit()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var visitId = await db.Set<ProductsSurvey>().Select(a => a.VisitId).FirstAsync();
        var detail = await new VisitPlanningService(db, new Clock()).GetVisitAsync(visitId, CancellationToken.None);
        var expected = await db.Set<ManufacturersSurvey>().CountAsync(a => a.VisitId == visitId)
                       + await db.Set<BrandsSurvey>().CountAsync(a => a.VisitId == visitId)
                       + await db.Set<ProductsSurvey>().CountAsync(a => a.VisitId == visitId);
        Assert.Equal(expected, detail.Answers.Count);
        output.WriteLine($"visit {visitId}: {detail.Answers.Count} answers, {detail.Campaigns.Count} campaigns");
    }

    // ------------------------------------------------------------------ full cycle

    [Fact]
    public async Task Wizard_and_assignment_cycle_apply_legacy_rules()
    {
        if (!await CanConnectAsync()) return;
        var ct = CancellationToken.None;
        var tag = Guid.NewGuid().ToString("N")[..6];
        var now = DateTime.Now;
        var month = new MonthRef(now.Year, now.Month);

        await using var db = NewContext();
        var limits = Options.Create(new MobileOptions { MaxProducts = 1 }); // tiny cap so the refusal path runs
        var campaigns = new CampaignService(db, limits);
        var visits = new VisitPlanningService(db, new Clock());

        var customerId = await db.Set<Customer>().Select(c => c.CustomerId).FirstAsync();
        var deal = new Deal { CustomerId = customerId, DealName = "تعاقد" + tag, DealNameEn = "Deal" + tag, IsActive = true };
        db.Set<Deal>().Add(deal);
        await db.SaveChangesAsync(ct);
        var scheduleExisted = await db.Set<Schedule>().AnyAsync(s => s.MonthNo == month.Month && s.Year == month.Year, ct);
        long campaignId = 0;
        try
        {
            // ---- header + global name uniqueness (PLN-022)
            campaignId = await campaigns.CreateAsync(new CampaignHeaderRequest(deal.DealId, "حملة" + tag, "Campaign" + tag, null), ct);
            await Assert.ThrowsAsync<RequestValidationException>(() => campaigns.CreateAsync(new CampaignHeaderRequest(deal.DealId, "حملة" + tag, "Other" + tag, null), ct));
            // PLN-023: a new campaign is not published (the DB default is 1, so EF must send the value)
            Assert.False(await db.Set<Campaign>().Where(c => c.CampaignId == campaignId).Select(c => c.IsPublished).SingleAsync(ct));

            // ---- scope: a product brings its brand (PLN-031); brand of an unselected manufacturer is dropped (PLN-027)
            await Assert.ThrowsAsync<RequestValidationException>(() => campaigns.SaveScopeAsync(campaignId, new CampaignScope([], [], [], []), ct)); // PLN-024
            var product = await db.Set<Product>().Where(p => p.IsActive && p.Brand.IsActive && p.Brand.Manufacturer.IsActive)
                .Select(p => new { p.ProductId, p.BrandId, p.Brand.ManufacturerId }).FirstAsync(ct);
            var otherBrand = await db.Set<Brand>().Where(b => b.ManufacturerId != product.ManufacturerId).Select(b => b.BrandId).FirstAsync(ct);
            var outlet = await db.Set<Outlet>().Where(o => o.IsActive).Select(o => new { o.OutletId, o.DistrictId }).FirstAsync(ct);
            var scope = await campaigns.SaveScopeAsync(campaignId, new CampaignScope([], [product.ManufacturerId], [otherBrand], [product.ProductId]), ct);
            Assert.Equal([product.BrandId], scope.Scope.BrandIds);
            Assert.Equal([product.ProductId], scope.Scope.ProductIds);

            // ---- report set: questions linked, cap refusal reported (PLN-052/056)
            var report = await db.Set<SurveysReport>().Where(sr => sr.SurveyId == SurveyIds.ProductSurvey && sr.Report.IsActive && sr.Report.ReportsQuestions.Count > 1)
                .Select(sr => sr.ReportId).FirstAsync(ct);
            await Assert.ThrowsAsync<BusinessRuleException>(() => campaigns.ConfigureAsync(campaignId, new ConfigureRequest([1]), ct)); // PLN-061
            var saved = await campaigns.SaveReportSetAsync(campaignId, null,
                new ReportSetRequest(SurveyIds.ProductSurvey, report, "مجموعة" + tag, "Set+" + tag + "#", ChainFilter.All, null, null, null, 21, null, null, null, [product.ProductId]), ct);
            Assert.NotEmpty(saved.CapExceeded);
            var set = await db.Set<ReportSet>().AsNoTracking().FirstAsync(r => r.ReportSetId == saved.ReportSetId, ct);
            Assert.Equal("SetPlus" + tag + "_", set.ReportSetNameEn); // PLN-043
            Assert.Null(set.ChainId);
            Assert.Equal(4, set.GroupedBy);
            Assert.Equal(1, await db.Set<CampaignsProductsQuestion>().CountAsync(x => x.ReportSetId == saved.ReportSetId, ct));
            var dupSet = new ReportSetRequest(SurveyIds.ProductSurvey, report, "مجموعة" + tag, "Another" + tag, null, null, null, null, null, null, null, null, [product.ProductId]);
            await Assert.ThrowsAsync<RequestValidationException>(() => campaigns.SaveReportSetAsync(campaignId, null, dupSet, ct)); // PLN-042

            // ---- periods: enclosing overlap is refused (D-07)
            await campaigns.SavePeriodAsync(campaignId, null, new PeriodRequest("فترة" + tag, "P" + tag, new(2030, 1, 10), new(2030, 1, 20), null), ct);
            var overlap = await Assert.ThrowsAsync<BusinessRuleException>(() =>
                campaigns.SavePeriodAsync(campaignId, null, new PeriodRequest("فترة2" + tag, "P2" + tag, new(2030, 1, 1), new(2030, 1, 31), null), ct));
            Assert.Equal("PLN-072", overlap.RuleId);

            // ---- configure: first format mandatory, format 3 ignored (PLN-075)
            await campaigns.ConfigureAsync(campaignId, new ConfigureRequest([3, 4]), ct);
            var detail = await campaigns.GetAsync(campaignId, ct);
            Assert.True(detail.IsConfigured);
            Assert.Equal([1L, 4L], detail.ExportFormatIds.Order().ToList());

            // ---- assignment: schedule get-or-create, details pending, district auto-added (PLN-095..097)
            var surveyors = await visits.SurveyorsAsync(ct);
            var surveyor = surveyors[0].Id;
            await Assert.ThrowsAsync<RequestValidationException>(() =>
                visits.AssignAsync(new AssignRequest(surveyor, month.Year - 1, month.Month, campaignId, [outlet.OutletId]), ct)); // past month
            await visits.AssignAsync(new AssignRequest(surveyor, month.Year, month.Month, campaignId, [outlet.OutletId]), ct);
            await visits.AssignAsync(new AssignRequest(surveyor, month.Year, month.Month, campaignId, [outlet.OutletId]), ct); // second frequency
            var plan = await visits.GetPlanAsync(surveyor, month, ct);
            var mine = plan.Districts.SelectMany(d => d.Visits).Where(v => v.Campaigns.Any(c => c.Id == campaignId)).OrderBy(v => v.VisitFreqNo).ToList();
            Assert.Equal(2, mine.Count);
            Assert.Equal(mine[0].VisitFreqNo + 1, mine[1].VisitFreqNo);
            Assert.All(mine, v => Assert.Equal(SurveyIds.VisitPending, v.StatusId));
            Assert.Contains(outlet.DistrictId, (await campaigns.GetAsync(campaignId, ct)).Scope.DistrictIds);
            var outlets = await visits.SearchOutletsAsync(new OutletSearch(month.Year, month.Month, outlet.DistrictId, null, null, null), ct);
            Assert.True(outlets.Single().Outlets.Single(o => o.OutletId == outlet.OutletId).Assigned);

            // ---- the district now holds visits, so removing it from the scope keeps it
            var kept = await campaigns.SaveScopeAsync(campaignId, new CampaignScope([], [product.ManufacturerId], [], [product.ProductId]), ct);
            Assert.Contains(outlet.DistrictId, kept.DistrictsKeptBecauseVisited);

            // ---- campaign with visits cannot be deleted
            await Assert.ThrowsAsync<ConflictException>(() => campaigns.DeleteAsync(campaignId, ct));

            // ---- completed visits are never removed; removing the first renumbers the second (PLN-098/099, D-12)
            var detailRow = await db.Set<VisitDetail>().FirstAsync(d => d.VisitId == mine[1].VisitId, ct);
            detailRow.StatusId = SurveyIds.VisitCompleted;
            await db.SaveChangesAsync(ct);
            var blocked = await visits.RemoveAsync(new VisitIdsRequest([mine[1].VisitId]), ct);
            Assert.Equal([mine[1].VisitId], blocked.Skipped);
            detailRow.StatusId = SurveyIds.VisitPending;
            await db.SaveChangesAsync(ct);
            await visits.RemoveAsync(new VisitIdsRequest([mine[0].VisitId]), ct);
            Assert.False(await db.Set<Visit>().AnyAsync(v => v.VisitId == mine[0].VisitId, ct));
            Assert.Equal(mine[0].VisitFreqNo, await db.Set<Visit>().Where(v => v.VisitId == mine[1].VisitId).Select(v => v.VisitFreqNo).FirstAsync(ct));

            // ---- copy to next month keeps the campaign (D-11)
            var next = month.Month == 12 ? new MonthRef(month.Year + 1, 1) : new MonthRef(month.Year, month.Month + 1);
            var nextExisted = await db.Set<Schedule>().AnyAsync(s => s.MonthNo == next.Month && s.Year == next.Year, ct);
            await visits.CopyAsync(new CopyRequest([mine[1].VisitId], next.Year, next.Month), ct);
            var copied = (await visits.GetPlanAsync(surveyor, next, ct)).Districts.SelectMany(d => d.Visits).Single(v => v.Campaigns.Any(c => c.Id == campaignId));
            output.WriteLine($"copied visit {copied.VisitId} to {next.Month}/{next.Year}");

            // ---- clean up visits through the service
            await visits.RemoveAsync(new VisitIdsRequest([mine[1].VisitId, copied.VisitId]), ct);
            if (!nextExisted) await db.Set<Schedule>().Where(s => s.MonthNo == next.Month && s.Year == next.Year && !s.Visits.Any()).ExecuteDeleteAsync(ct);
        }
        finally
        {
            await using var clean = NewContext();
            if (campaignId > 0)
            {
                var visitIds = await clean.Set<CampaignsVisit>().Where(v => v.CampaignId == campaignId).Select(v => v.VisitId).ToListAsync(ct);
                await clean.Set<CampaignsVisit>().Where(v => v.CampaignId == campaignId).ExecuteDeleteAsync(ct);
                await clean.Set<VisitDetail>().Where(v => visitIds.Contains(v.VisitId)).ExecuteDeleteAsync(ct);
                await clean.Set<Visit>().Where(v => visitIds.Contains(v.VisitId)).ExecuteDeleteAsync(ct);
                await new CampaignService(clean, Options.Create(new MobileOptions())).DeleteAsync(campaignId, ct);
            }
            await clean.Set<Deal>().Where(d => d.DealId == deal.DealId).ExecuteDeleteAsync(ct);
            if (!scheduleExisted) await clean.Set<Schedule>().Where(s => s.MonthNo == month.Month && s.Year == month.Year && !s.Visits.Any()).ExecuteDeleteAsync(ct);
        }
    }
}
