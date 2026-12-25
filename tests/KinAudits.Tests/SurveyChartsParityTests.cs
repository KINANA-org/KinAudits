using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Reports;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>
/// Golden-master parity for the Angular survey charts: the numbers behind each chart must equal what the legacy procedure
/// gives the RDL. Pilot: the manufacturer yes/no chart against rpt_Manufacture_YesNo_Chart (Manufacturers_YesNo_Chart.rdl),
/// per month and manufacturer: the "yes" visits (SUM(answer)) and the completed campaign visits (OutletCount).
/// The sandbox's June–July 2017 data has one campaign, so the D-22 fix (count the campaign's visits only) changes nothing there.
/// Read-only; skipped when the sandbox database is unreachable. Each legacy call takes about 20 seconds.
/// </summary>
public sealed class SurveyChartsParityTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private const long Campaign = 75, June2017 = 713, July2017 = 716;

    [Theory]
    [InlineData(68L, true, June2017, July2017, "", false)]   // Coolers Availability = yes, every manufacturer
    [InlineData(23L, false, June2017, July2017, "", true)]   // Top Shop = no, in one city
    [InlineData(36L, true, June2017, June2017, "46,54", false)] // Promotional Materials = yes, two manufacturers, one month
    public async Task Manufacturer_yes_no_matches_the_legacy_procedure(long questionId, bool yes, long from, long to, string manufacturers, bool oneCity)
    {
        if (!await CanConnectAsync()) { output.WriteLine("Sandbox DB not available - skipped."); return; }

        long? cityId = oneCity
            ? (await QueryAsync($"""
                SELECT TOP 1 r.cityId FROM visits v JOIN campaignsVisits cv ON cv.visitId = v.visitId AND cv.campaignId = {Campaign}
                JOIN visitDetails vd ON vd.visitId = v.visitId AND vd.statusId = 3 JOIN outlets o ON o.outletId = v.outletId
                JOIN districts d ON d.districtId = o.districtId JOIN regions r ON r.regionId = d.regionId
                WHERE v.scheduleId BETWEEN {from} AND {to} GROUP BY r.cityId ORDER BY COUNT(*) DESC
                """, r => r.GetInt64(0))).Single()
            : null;
        var manufacturerIds = manufacturers.Split(',', StringSplitOptions.RemoveEmptyEntries).Select(long.Parse).ToList();

        var legacyRows = await SpAsync("rpt_Manufacture_YesNo_Chart",
            r => new
            {
                ScheduleId = Convert.ToInt64(r["scheduleId"]), ManufacturerId = Convert.ToInt64(r["manufacturerId"]),
                Answer = Convert.ToInt32(r["Answer"]), OutletCount = Convert.ToInt32(r["OutletCount"]),
            },
            ("@campaignId", (int)Campaign), ("@manufacturerId", manufacturerIds.Count == 0 ? "-99" : manufacturers),
            ("@outletId", -99), ("@chainId", -99), ("@outletTypeId", -99), ("@districtId", -99), ("@regionId", -99),
            ("@cityId", (int)(cityId ?? -99)), ("@fromScheduleId", from), ("@toScheduleId", to),
            ("@answer", yes ? "نعم" : "لا"), ("@questionId", (int)questionId), ("@fromPeriodId", -99), ("@toPeriodId", -99),
            // The legacy end-date sentinel is mistyped (D-17), so a wide real range stands in for "no dates".
            ("@startDate", new DateTime(2000, 1, 1)), ("@endDate", new DateTime(2100, 1, 1)));
        Assert.NotEmpty(legacyRows);
        // The RDL charts SUM(answer) per month and manufacturer, over OutletCount (the same for every row of a month).
        var legacy = legacyRows.GroupBy(x => (x.ScheduleId, x.ManufacturerId)).ToDictionary(g => g.Key, g => g.Sum(x => x.Answer));
        var legacyOutlets = legacyRows.GroupBy(x => x.ScheduleId).ToDictionary(g => g.Key, g => g.Select(x => x.OutletCount).Distinct().Single());

        await using var db = new KinAuditsDbContext(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);
        var chart = await new SurveyChartsService(db).ManufacturerYesNoAsync(new ManufacturerYesNoQuery(
            Campaign, questionId, yes, from, to, manufacturerIds, CityId: cityId), CancellationToken.None);

        var cells = chart.Cells.ToDictionary(c => (c.ScheduleId, c.ManufacturerId), c => c.Visits);
        Assert.Equal(legacy.OrderBy(x => x.Key), cells.OrderBy(x => x.Key));
        foreach (var (schedule, outlets) in legacyOutlets)
            Assert.Equal(outlets, chart.Months.Single(m => m.ScheduleId == schedule).Visits);
        Assert.Equal(cells.Keys.Select(k => k.ManufacturerId).Distinct().Order(), chart.Manufacturers.Select(m => m.Id).Order());

        output.WriteLine($"question {questionId} ({chart.QuestionEn}), {(yes ? "yes" : "no")}, city {cityId?.ToString() ?? "all"}: " +
                         $"{cells.Count} cells, months {string.Join(", ", chart.Months.Select(m => $"{m.MonthNameEn} {m.Year} = {m.Visits} visits"))}");
    }

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    private static async Task<List<T>> QueryAsync<T>(string sql, Func<SqlDataReader, T> map)
    {
        await using var c = new SqlConnection(Cs);
        await c.OpenAsync();
        await using var cmd = new SqlCommand(sql, c);
        await using var r = await cmd.ExecuteReaderAsync();
        var list = new List<T>();
        while (await r.ReadAsync()) list.Add(map(r));
        return list;
    }

    private static async Task<List<T>> SpAsync<T>(string name, Func<SqlDataReader, T> map, params (string Name, object Value)[] args)
    {
        await using var c = new SqlConnection(Cs);
        await c.OpenAsync();
        await using var cmd = new SqlCommand(name, c) { CommandType = CommandType.StoredProcedure, CommandTimeout = 300 };
        foreach (var (n, v) in args) cmd.Parameters.AddWithValue(n, v);
        await using var r = await cmd.ExecuteReaderAsync();
        var list = new List<T>();
        while (await r.ReadAsync()) list.Add(map(r));
        return list;
    }
}
