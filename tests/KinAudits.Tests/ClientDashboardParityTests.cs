using System.Data;
using System.Globalization;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.ClientPortal;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>
/// Golden-master parity for the client dashboard: every cell of the new pivots must equal the legacy CWS_* procedures,
/// for admin (all campaigns) and client (campaign list) scope, every location mode, several date windows and filters.
/// Read-only; skipped when the sandbox database is unreachable.
/// </summary>
public sealed class ClientDashboardParityTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private static readonly DateTime NoDate = new(1900, 9, 9);

    private sealed record Cell(long Location, long Column, decimal? Value);

    private sealed record Window(DateTime? From, DateTime? To)
    {
        public DateTime SpFrom => From ?? NoDate;
        public DateTime SpTo => To?.AddDays(1).AddSeconds(-1) ?? NoDate;
        public DateTime? ToExclusive => To?.AddDays(1);
    }

    private static readonly Window[] Windows =
    [
        new(null, null),
        new(new DateTime(2017, 6, 1), new DateTime(2017, 6, 30)),
        new(new DateTime(2017, 7, 1), new DateTime(2017, 7, 31)),
        new(new DateTime(2017, 6, 15), new DateTime(2017, 7, 10)),
    ];

    [Fact]
    public async Task Dashboard_pivots_match_the_legacy_procedures()
    {
        if (!await CanConnectAsync()) { output.WriteLine("Sandbox DB not available - skipped."); return; }

        var campaigns = await QueryAsync("SELECT DISTINCT campaignId FROM campaignsVisits", r => r.GetInt64(0));
        var cities = await QueryAsync(
            "SELECT DISTINCT TOP 3 r.cityId FROM visitDetails vd JOIN visits v ON v.visitId = vd.visitId JOIN outlets o ON o.outletId = v.outletId " +
            "JOIN districts d ON d.districtId = o.districtId JOIN regions r ON r.regionId = d.regionId WHERE vd.statusId = 3 ORDER BY r.cityId", r => r.GetInt64(0));
        var category = (await QueryAsync(
            "SELECT TOP 1 p.categoryId FROM campaignsProducts cp JOIN products p ON p.productId = cp.productId GROUP BY p.categoryId ORDER BY COUNT(*) DESC",
            r => r.GetInt64(0))).Single();
        var doors = await QueryAsync("SELECT choiceTextEN FROM choices WHERE choiceListId = 3 ORDER BY choiceOrder", r => r.GetString(0));

        // Scopes: admin (every campaign, legacy '-99') and a client's campaign list.
        var scopes = new List<(IReadOnlyCollection<long>? Ids, string Sp)> { (null, "-99"), (campaigns, string.Join(",", campaigns)) };
        var locations = new List<(LocationMode Mode, long? City, int Sp)> { (LocationMode.All, null, -111), (LocationMode.Cities, null, -99) };
        locations.AddRange(cities.Select(c => (LocationMode.City, (long?)c, (int)c)));

        int pivots = 0, cells = 0;
        foreach (var (ids, spIds) in scopes)
        foreach (var (mode, city, spCity) in locations)
        foreach (var w in Windows)
        {
            PivotQuery Q(long? cat = null, long? use = null, string? door = null, CalculationMethod calc = CalculationMethod.Percentage) =>
                new(ids, mode, city, w.From, w.ToExclusive, cat, use, door, calc);

            // ---- availability (report 89: questions 41 and 44), with category and serve filters (RPT-031/032)
            foreach (var (cat, use) in new (long?, long?)[] { (null, null), (category, null), (null, 1), (null, 2) })
            {
                var legacy = await SpAsync("CWS_Products_Avilabilty_Pivot", r => new
                {
                    Cell = new Cell(Convert.ToInt64(r["LocationId"]), Convert.ToInt64(r["productId"]), ParseValue(r["AvilabilityPercentage"])),
                    Outlets = Convert.ToInt32(r["OutletCount"]), Label = (string)r["productName"], Location = r["LocationName"] as string,
                },
                    ("@campaignIds", spIds), ("@cityId", spCity), ("@categoryId", cat ?? -99), ("@packUseId", use ?? -99),
                    ("@questionIds", "41,44"), ("@startDate", w.SpFrom), ("@endDate", w.SpTo));
                await using var db = NewContext();
                var actual = await new DashboardPivotEngine(db).AvailabilityAsync(Q(cat, use), [41, 44], CancellationToken.None);

                AssertSame($"availability {Describe(spIds, spCity, w)} cat={cat} use={use}", legacy.Select(x => x.Cell), Cells(actual));
                foreach (var l in legacy)
                {
                    var row = actual.Rows.Single(r => r.LocationId == l.Cell.Location);
                    Assert.Equal(l.Outlets, row.OutletCount);
                    Assert.Equal(l.Location ?? "", row.LocationNameEn);
                    Assert.Equal(l.Label, string.Join("-", actual.Columns.Single(c => c.Id == l.Cell.Column).Lines));
                }
                pivots++; cells += legacy.Count;
            }

            // ---- coolers (question 53) for every door choice (RPT-034)
            foreach (var door in doors)
            {
                var legacy = await SpAsync("CWS_Manufacturer_Coolers_Pivot",
                    r => new Cell(Convert.ToInt64(r["LocationId"]), Convert.ToInt64(r["manufacturerId"]), Convert.ToDecimal(r["TotalValues"])),
                    ("@campaignIds", spIds), ("@cityId", spCity), ("@startDate", w.SpFrom), ("@endDate", w.SpTo), ("@doors", door));
                await using var db = NewContext();
                var actual = await new DashboardPivotEngine(db).CoolersAsync(Q(door: door), CancellationToken.None);
                AssertSame($"coolers {Describe(spIds, spCity, w)} doors={door}", legacy, Cells(actual));
                pivots++; cells += legacy.Count;
            }

            // ---- TopShop: yes/no question 23 and numeric question 26, both calculation methods (RPT-035/036)
            foreach (var (question, sp) in new[] { (23L, "CWS_Manufacturer_YesNo_Pivot"), (26L, "CWS_Manufacturer_NumVal_Pivot") })
            foreach (var calc in new[] { CalculationMethod.Percentage, CalculationMethod.Number })
            {
                var legacy = await SpAsync(sp, r => new
                {
                    Cell = new Cell(Convert.ToInt64(r["LocationId"]), Convert.ToInt64(r["manufacturerId"]), ParseValue(r["TotalValues"])),
                    Outlets = Convert.ToInt32(r["OutletCount"]),
                },
                    ("@campaignIds", spIds), ("@cityId", spCity), ("@questionId", question),
                    ("@startDate", w.SpFrom), ("@endDate", w.SpTo), ("@calculationMethod", (int)calc));
                await using var db = NewContext();
                var actual = await new DashboardPivotEngine(db).TopShopAsync(Q(calc: calc), question, CancellationToken.None);
                AssertSame($"{sp} {Describe(spIds, spCity, w)} calc={calc}", legacy.Select(x => x.Cell), Cells(actual));
                foreach (var l in legacy) Assert.Equal(l.Outlets, actual.Rows.Single(r => r.LocationId == l.Cell.Location).OutletCount);
                pivots++; cells += legacy.Count;
            }
        }

        output.WriteLine($"{pivots} pivots compared, {cells} cells identical.");
        Assert.True(cells > 1000, "Expected the comparison to cover real data.");
    }

    private static IEnumerable<Cell> Cells(PivotResult p) =>
        p.Rows.SelectMany(r => r.Values.Select(v => new Cell(r.LocationId, v.Key, v.Value)));

    private static void AssertSame(string what, IEnumerable<Cell> legacy, IEnumerable<Cell> actual)
    {
        var l = legacy.Distinct().OrderBy(c => c.Location).ThenBy(c => c.Column).ToList();
        var a = actual.OrderBy(c => c.Location).ThenBy(c => c.Column).ToList();
        var missing = l.Except(a).Take(5).ToList();
        var extra = a.Except(l).Take(5).ToList();
        Assert.True(missing.Count == 0 && extra.Count == 0,
            $"{what}: legacy-only {string.Join("; ", missing)} | new-only {string.Join("; ", extra)}");
    }

    private static string Describe(string ids, int city, Window w) => $"campaigns={ids} city={city} {w.From:yyyy-MM-dd}..{w.To:yyyy-MM-dd}";

    /// <summary>"57 % " / "57%" / "12" → number; "NA" or NULL → null.</summary>
    private static decimal? ParseValue(object value)
    {
        if (value is DBNull or null) return null;
        var text = value.ToString()!.Replace("%", "").Trim();
        return text == "NA" ? null : decimal.Parse(text, CultureInfo.InvariantCulture);
    }

    private static KinAuditsDbContext NewContext() =>
        new(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);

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
