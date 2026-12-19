using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using KinAudits.Application.Common;
using KinAudits.Application.Planning;
using KinAudits.Domain.Entities;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>
/// Execution definitions and report definitions against the restored legacy sandbox:
/// read paths compared with the legacy procedures, write paths run through a full cycle that cleans up.
/// The EF-generated SQL is written to the test output (run with --logger "console;verbosity=detailed").
/// </summary>
public sealed class ExecutionReportParityTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private KinAuditsDbContext NewContext(bool logSql = false)
    {
        var b = new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs);
        if (logSql) b.LogTo(output.WriteLine, [DbLoggerCategory.Database.Command.Name], LogLevel.Information).EnableSensitiveDataLogging();
        return new KinAuditsDbContext(b.Options);
    }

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

    private static async Task<List<Dictionary<string, object?>>> ExecAsync(string sp, params (string Name, object? Value)[] args)
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        await using var cmd = new SqlCommand(sp, cn) { CommandType = CommandType.StoredProcedure };
        foreach (var (name, value) in args) cmd.Parameters.AddWithValue(name, value ?? DBNull.Value);
        await using var rd = await cmd.ExecuteReaderAsync();
        var rows = new List<Dictionary<string, object?>>();
        while (await rd.ReadAsync())
        {
            var row = new Dictionary<string, object?>(StringComparer.OrdinalIgnoreCase);
            for (var i = 0; i < rd.FieldCount; i++) row[rd.GetName(i)] = rd.IsDBNull(i) ? null : rd.GetValue(i);
            rows.Add(row);
        }
        return rows;
    }

    // ================================================================== executions

    [Fact]
    public async Task Execution_search_matches_BE_Execution_Search()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var sample = await db.Set<Execution>().AsNoTracking()
            .Select(e => new { e.CampaignId, e.Campaign.DealId, e.StatusId, e.ExecutionStartTime, e.ExecutionEndTime }).FirstOrDefaultAsync();
        if (sample is null) { output.WriteLine("no executions in the sandbox"); return; }

        var end = sample.ExecutionEndTime ?? sample.ExecutionStartTime;
        var cases = new (string Label, long? Deal, long? Campaign, DateTime? Month, long? Status)[]
        {
            ("all", null, null, null, null),
            ("deal", sample.DealId, null, null, null),
            ("campaign", null, sample.CampaignId, null, null),
            ("status", null, null, null, sample.StatusId),
            ("status 21", null, null, null, ExecutionStatus.Pending),
            ("start month", null, null, sample.ExecutionStartTime, null),
            ("end month", null, null, end, null),
            ("empty month", null, null, new DateTime(2001, 1, 15), null),
            ("all filters", sample.DealId, sample.CampaignId, end, sample.StatusId),
        };

        var svc = new ExecutionService(db, new Clock());
        foreach (var c in cases)
        {
            var legacy = await ExecAsync("BE_Execution_Search", ("@dealId", c.Deal), ("@campaignId", c.Campaign), ("@date", c.Month?.Date), ("@statusId", c.Status));
            var mine = await svc.SearchAsync(new ExecutionQuery(c.Deal, c.Campaign, c.Month?.Year, c.Month?.Month, c.Status), CancellationToken.None);
            output.WriteLine($"{c.Label}: legacy {legacy.Count}, new {mine.Count}");

            Assert.Equal(legacy.Select(r => Convert.ToInt64(r["executionId"])).Order(), mine.Select(m => m.ExecutionId).Order());
            // same ORDER BY executionEndTime DESC (ties may differ: legacy has no tie-break)
            Assert.Equal(legacy.Select(r => r["executionEndTime"] as DateTime?), mine.Select(m => m.ExecutionEndTime));
            foreach (var m in mine)
            {
                var l = legacy.Single(r => Convert.ToInt64(r["executionId"]) == m.ExecutionId);
                Assert.Equal(l["executionName"], m.ExecutionName);
                Assert.Equal(l["campaignName"], m.CampaignName);
                Assert.Equal(l["FromPeriodName"], m.FromPeriodName);
                Assert.Equal(l["ToPeriodName"], m.ToPeriodName);
                // legacy CONCAT gives "-" when there is no schedule; the port returns NULL
                Assert.Equal(l["FromScheduleName"] as string == "-" ? null : l["FromScheduleName"], m.FromScheduleName);
                Assert.Equal(l["ToScheduleName"] as string == "-" ? null : l["ToScheduleName"], m.ToScheduleName);
            }
        }
    }

    [Fact]
    public async Task Execution_detail_matches_BE_Execution_SelectDetailsById_window()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var svc = new ExecutionService(db, new Clock());
        var ids = await db.Set<Execution>().Select(e => e.ExecutionId).ToListAsync();
        foreach (var id in ids)
        {
            var l = (await ExecAsync("BE_Execution_SelectDetailsById", ("@executionId", id))).Single();
            var m = await svc.GetAsync(id, CancellationToken.None);
            Assert.Equal(l["statusName"], m.StatusName);
            Assert.Equal(l["campaignNameEN"], m.CampaignNameEn);
            var (sd, ed) = m.IntervalTypeId switch
            {
                ExecutionInterval.Periods => ("period_SD", "period_ED"),
                ExecutionInterval.Schedules => ("schedule_SD", "schedule_ED"),
                _ => ("date_SD", "date_ED"),
            };
            Assert.Equal(AsDate(l[sd]), m.WindowStart);
            Assert.Equal(AsDate(l[ed]), m.WindowEnd);
            output.WriteLine($"execution {id} type {m.IntervalTypeId}: {m.WindowStart:s} .. {m.WindowEnd:s}");
        }

        // period_ED / date_* are varchar in the view ("yyyy-MM-dd 23:59:59.00")
        static DateTime? AsDate(object? v) => v switch { null => null, DateTime d => d, string s => DateTime.Parse(s, System.Globalization.CultureInfo.InvariantCulture), _ => null };
    }

    [Fact]
    public async Task Execution_options_match_legacy_lookups()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var campaignId = await db.Set<Campaign>().Select(c => c.CampaignId).FirstAsync();
        var o = await new ExecutionService(db, new Clock()).OptionsAsync(campaignId, CancellationToken.None);

        Assert.Equal((await ExecAsync("BE_IntervalType_SelectAll")).Select(r => Convert.ToInt64(r["intervalTypeId"])).Order(), o.IntervalTypes.Select(i => i.Id).Order());
        Assert.Equal((await ExecAsync("BE_Execution_SelectAllStatus")).Select(r => Convert.ToInt64(r["statusId"])).Order(), o.Statuses.Select(i => i.Id).Order());
        Assert.Equal((await ExecAsync("BE_periods_SelectAll", ("@campaignId", campaignId))).Select(r => Convert.ToInt64(r["periodId"])).Order(), o.Periods.Select(i => i.Id).Order());
        var schedules = await ExecAsync("BE_Schedule_SelectAll");
        Assert.Equal(schedules.Select(r => Convert.ToInt64(r["scheduleId"])), o.Schedules.Select(s => s.ScheduleId)); // same order
        Assert.Equal(schedules.Select(r => (string)r["scheduleName"]!), o.Schedules.Select(s => s.Name));
    }

    [Fact]
    public async Task Execution_cycle_applies_PLN_120_to_131()
    {
        if (!await CanConnectAsync()) return;
        var ct = CancellationToken.None;
        await using var db = NewContext();
        var svc = new ExecutionService(db, new Clock());
        var campaignId = await db.Set<Campaign>().Select(c => c.CampaignId).FirstAsync(ct);
        var schedules = await db.Set<Schedule>().OrderBy(s => s.Year).ThenBy(s => s.MonthNo)
            .Select(s => new { s.ScheduleId, s.Year, s.MonthNo, s.MonthNoNavigation.MonthNameEn }).Take(2).ToListAsync(ct);
        var created = new List<long>();
        try
        {
            // type 3, dates: names, "/" -> "-", pending status, flags (PLN-123..125)
            var id = await svc.CreateAsync(new ExecutionRequest(campaignId, ExecutionInterval.Dates, FromDate: new(2030, 1, 5), ToDate: new(2030, 2, 6), FromPeriodId: 999), ct);
            created.Add(id);
            var e = await db.Set<Execution>().AsNoTracking().SingleAsync(x => x.ExecutionId == id, ct);
            Assert.Equal("From Date 05-01-2030 To Date 06-02-2030", e.ExecutionNameEn);
            Assert.Equal("من تاريخ 05-01-2030 الي تاريخ 06-02-2030", e.ExecutionName);
            Assert.Equal(ExecutionStatus.Pending, e.StatusId);
            Assert.True(e is { IsPublished: true, IsActive: true, IsAutomatic: false, ExecutionEndTime: null, FromPeriodId: null });
            var detail = await svc.GetAsync(id, ct);
            Assert.Equal(new DateTime(2030, 1, 5), detail.WindowStart);
            Assert.Equal(new DateTime(2030, 2, 6, 23, 59, 59), detail.WindowEnd);

            await Assert.ThrowsAsync<RequestValidationException>(() =>
                svc.CreateAsync(new ExecutionRequest(campaignId, ExecutionInterval.Dates, FromDate: new(2030, 2, 1), ToDate: new(2030, 1, 1)), ct));
            await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateAsync(new ExecutionRequest(campaignId, 9), ct));

            // type 2, schedules (PLN-122): reversed range refused; names from monthNameEN-year
            if (schedules.Count == 2)
            {
                await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateAsync(
                    new ExecutionRequest(campaignId, ExecutionInterval.Schedules, FromScheduleId: schedules[1].ScheduleId, ToScheduleId: schedules[0].ScheduleId), ct));
                await svc.UpdateAsync(id, new ExecutionRequest(campaignId, ExecutionInterval.Schedules, FromScheduleId: schedules[0].ScheduleId, ToScheduleId: schedules[1].ScheduleId), ct);
                e = await db.Set<Execution>().AsNoTracking().SingleAsync(x => x.ExecutionId == id, ct);
                Assert.Equal($"From Month {schedules[0].MonthNameEn}-{schedules[0].Year} To Month {schedules[1].MonthNameEn}-{schedules[1].Year}", e.ExecutionNameEn);
                Assert.True(e is { FromDate: null, ToDate: null, StatusId: ExecutionStatus.Pending }); // other type cleared, status kept (PLN-126)
                detail = await svc.GetAsync(id, ct);
                Assert.Equal(new DateTime((int)schedules[0].Year, (int)schedules[0].MonthNo, 1), detail.WindowStart);
            }

            // PLN-128: done executions cannot be edited
            await db.Set<Execution>().Where(x => x.ExecutionId == id).ExecuteUpdateAsync(s => s.SetProperty(x => x.StatusId, ExecutionStatus.Done), ct);
            db.ChangeTracker.Clear(); // each API request has its own context; ExecuteUpdate bypasses the tracker
            var rule = await Assert.ThrowsAsync<BusinessRuleException>(() =>
                svc.UpdateAsync(id, new ExecutionRequest(campaignId, ExecutionInterval.Dates, FromDate: new(2030, 1, 1), ToDate: new(2030, 1, 2)), ct));
            Assert.Equal("PLN-128", rule.RuleId);

            // listed by the month filter (start time = now)
            var now = DateTime.Now;
            Assert.Contains(await svc.SearchAsync(new ExecutionQuery(CampaignId: campaignId, Year: now.Year, Month: now.Month), ct), x => x.ExecutionId == id);

            // PLN-129: instances go with the execution
            await svc.DeleteAsync(id, ct);
            created.Remove(id);
            Assert.False(await db.Set<Execution>().AnyAsync(x => x.ExecutionId == id, ct));
            await Assert.ThrowsAsync<NotFoundException>(() => svc.DeleteAsync(id, ct));
        }
        finally
        {
            foreach (var id in created) await db.Set<Execution>().Where(x => x.ExecutionId == id).ExecuteDeleteAsync(ct);
        }
    }

    // ================================================================== report definitions

    [Fact]
    public async Task Report_search_matches_BE_Reports_Search()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var svc = new ReportDefinitionService(db);
        var word = await db.Set<Report>().Select(r => r.ReportName).FirstAsync();
        word = word.Split(' ', StringSplitOptions.RemoveEmptyEntries).OrderByDescending(w => w.Length).First();
        var wordEn = await db.Set<Report>().Select(r => r.ReportNameEn).FirstAsync();
        wordEn = wordEn.Split(' ', StringSplitOptions.RemoveEmptyEntries).OrderByDescending(w => w.Length).First();

        var cases = new (string Label, long? Survey, string? Name, bool? Active, long? Type)[]
        {
            ("all", null, null, null, null),
            ("survey 1", 1, null, null, null),
            ("survey 2", 2, null, null, null),
            ("survey 3", 3, null, null, null),
            ("survey 4", 4, null, null, null),
            ("active", null, null, true, null),
            ("inactive", null, null, false, null),
            ("type 8", null, null, null, ReportTypeIds.Sum),
            ("type 1", null, null, null, 1),
            ("arabic name", null, word, null, null),
            ("english name", null, wordEn, null, null),
            ("combined", 4, null, true, 1),
        };
        foreach (var c in cases)
        {
            var legacy = await ExecAsync("BE_Reports_Search", ("@surveyId", c.Survey), ("@reportNameEn", c.Name), ("@reportName", c.Name), ("@isActive", c.Active), ("@reportTypeId", c.Type));
            var mine = await svc.SearchAsync(new ReportQuery(c.Survey, c.Name, c.Active, c.Type), CancellationToken.None);
            output.WriteLine($"{c.Label}: legacy {legacy.Count}, new {mine.Count}");
            Assert.Equal(legacy.Select(r => Convert.ToInt64(r["reportId"])), mine.Select(m => m.ReportId)); // same rows, same order
            Assert.Equal(legacy.Select(r => (string)r["reportTypeName"]!), mine.Select(m => m.ReportTypeName));
            Assert.Equal(legacy.Select(r => (string)r["remarks"]!), mine.Select(m => m.Remarks));
        }
    }

    [Fact]
    public async Task Report_detail_and_questions_match_legacy()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext();
        var svc = new ReportDefinitionService(db);
        foreach (var id in await db.Set<Report>().Select(r => r.ReportId).ToListAsync())
        {
            var head = (await ExecAsync("BE_Reports_SelectbyId", ("@reportId", id))).Single();
            var questions = await ExecAsync("BE_Questions_SelectByReportId", ("@reportId", id));
            var m = await svc.GetAsync(id, CancellationToken.None);
            Assert.Equal(head["reportName"], m.ReportName);
            Assert.Equal(head["hasAnswerChoices"] as bool?, m.HasAnswerChoices);
            Assert.Equal(questions.Select(q => Convert.ToInt64(q["questionId"])).Order(), m.Questions.Select(q => q.QuestionId).Order());
        }
        foreach (var survey in new long[] { 1, 2, 3, 4 })
        {
            var legacy = (await ExecAsync("BE_Questions_SelectAllbySurveyId", ("@surveyId", survey)))
                .Where(q => Convert.ToInt64(q["answerFormatId"]) != ReportTypeIds.ExcludedAnswerFormat).Select(q => Convert.ToInt64(q["questionId"]));
            var mine = await svc.CandidateQuestionsAsync(survey, CancellationToken.None);
            Assert.Equal(legacy.Order(), mine.Select(q => q.Id).Order());
        }
    }

    [Fact]
    public async Task Report_cycle_applies_PLN_171_to_174()
    {
        if (!await CanConnectAsync()) return;
        var ct = CancellationToken.None;
        var tag = Guid.NewGuid().ToString("N")[..6];
        await using var db = NewContext();
        var svc = new ReportDefinitionService(db);
        var survey = await db.Set<SurveysQuestion>().Where(sq => sq.Question.AnswerFormatId != 1)
            .GroupBy(sq => sq.SurveyId).Where(g => g.Count() >= 3).Select(g => g.Key).FirstAsync(ct);
        var q = (await svc.CandidateQuestionsAsync(survey, ct)).Select(x => x.Id).Take(3).ToList();
        var created = new List<long>();
        try
        {
            // sum (PLN-172)
            await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateSumAsync(new SumReportRequest(survey, "تقرير" + tag, "Sum" + tag, null, [q[0]]), ct));
            await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateSumAsync(new SumReportRequest(survey, "تقرير" + tag, "مجموع", null, [q[0], q[1]]), ct));
            var sumId = await svc.CreateSumAsync(new SumReportRequest(survey, "تقرير" + tag, "Sum" + tag, " r ", [q[0], q[1]]), ct);
            created.Add(sumId);
            var sum = await db.Set<Report>().AsNoTracking().Include(r => r.ReportsQuestions).Include(r => r.SurveysReports).SingleAsync(r => r.ReportId == sumId, ct);
            Assert.True(sum is { ReportTypeId: ReportTypeIds.Sum, IsAppRecord: false, IsDefault: false, IsActive: true, Remarks: "r" });
            Assert.All(sum.ReportsQuestions, l => Assert.True(l is { IsRequiredQuestion: true, QuestionOrder: false }));
            Assert.Equal(survey, sum.SurveysReports.Single().SurveyId);
            Assert.False(sum.SurveysReports.Single().IsCoolerReport);

            // listed through the legacy search too
            var legacy = await ExecAsync("BE_Reports_Search", ("@surveyId", survey), ("@reportNameEn", "Sum" + tag), ("@reportName", "Sum" + tag), ("@isActive", null), ("@reportTypeId", null));
            Assert.Equal(sumId, Convert.ToInt64(legacy.Single()["reportId"]));

            // update re-activates and replaces the questions (PLN-174)
            await svc.SetActiveAsync(sumId, false, ct);
            db.ChangeTracker.Clear(); // as a new request would
            await svc.UpdateSumAsync(sumId, new SumReportRequest(survey, "تقرير" + tag, "Sum2" + tag, null, [q[1], q[2]]), ct);
            sum = await db.Set<Report>().AsNoTracking().Include(r => r.ReportsQuestions).SingleAsync(r => r.ReportId == sumId, ct);
            Assert.True(sum.IsActive);
            Assert.Equal([q[1], q[2]], sum.ReportsQuestions.Select(l => l.QuestionId).Order().ToList());

            // percentage (PLN-173) with explicit numerator / denominator (D-32)
            await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreatePercentageAsync(new PercentageReportRequest(survey, "نسبة" + tag, "Pct" + tag, null, q[0], q[0]), ct));
            var pctId = await svc.CreatePercentageAsync(new PercentageReportRequest(survey, "نسبة" + tag, "Pct" + tag, null, q[0], q[1]), ct);
            created.Add(pctId);
            var pct = await svc.GetAsync(pctId, ct);
            Assert.Equal((q[0], q[1]), (pct.NumeratorQuestionId!.Value, pct.DenominatorQuestionId!.Value));
            await svc.UpdatePercentageAsync(pctId, new PercentageReportRequest(survey, "نسبة" + tag, "Pct" + tag, null, q[1], q[0]), ct); // swap
            pct = await svc.GetAsync(pctId, ct);
            Assert.Equal((q[1], q[0]), (pct.NumeratorQuestionId!.Value, pct.DenominatorQuestionId!.Value));
            await Assert.ThrowsAsync<BusinessRuleException>(() => svc.UpdateSumAsync(pctId, new SumReportRequest(survey, "x", "x", null, [q[0], q[1]]), ct));

            // header edit on any type
            await svc.UpdateHeaderAsync(pctId, new ReportHeaderRequest("نسبة2" + tag, "Pct2" + tag, false, "note"), ct);
            Assert.False((await svc.GetAsync(pctId, ct)).IsActive);

            // PLN-171: only types 7 / 8 can be deleted
            var system = await db.Set<Report>().Where(r => r.ReportTypeId != 7 && r.ReportTypeId != 8).Select(r => r.ReportId).FirstAsync(ct);
            await Assert.ThrowsAsync<BusinessRuleException>(() => svc.DeleteAsync(system, ct));
            foreach (var id in created.ToList())
            {
                await svc.DeleteAsync(id, ct);
                created.Remove(id);
                Assert.False(await db.Set<ReportsQuestion>().AnyAsync(l => l.ReportId == id, ct)); // FK cascade
                Assert.False(await db.Set<SurveysReport>().AnyAsync(l => l.ReportId == id, ct));
            }
        }
        finally
        {
            foreach (var id in created) await db.Set<Report>().Where(r => r.ReportId == id).ExecuteDeleteAsync(ct);
        }
    }

    // ================================================================== generated SQL (for review)

    [Fact]
    public async Task Log_generated_sql()
    {
        if (!await CanConnectAsync()) return;
        await using var db = NewContext(logSql: true);
        var ct = CancellationToken.None;
        output.WriteLine("---- ExecutionService.SearchAsync (all filters)");
        await new ExecutionService(db, new Clock()).SearchAsync(new ExecutionQuery(1, 1, 2024, 5, 23), ct);
        output.WriteLine("---- ExecutionService.GetAsync");
        try { await new ExecutionService(db, new Clock()).GetAsync(1, ct); } catch (NotFoundException) { }
        output.WriteLine("---- ReportDefinitionService.SearchAsync (all filters)");
        await new ReportDefinitionService(db).SearchAsync(new ReportQuery(4, "تقرير", true, 1), ct);
        output.WriteLine("---- ReportDefinitionService.SearchAsync (no survey)");
        await new ReportDefinitionService(db).SearchAsync(new ReportQuery(), ct);
        output.WriteLine("---- ReportDefinitionService.GetAsync");
        var id = await db.Set<Report>().Select(r => r.ReportId).FirstAsync(ct);
        await new ReportDefinitionService(db).GetAsync(id, ct);
    }
}
