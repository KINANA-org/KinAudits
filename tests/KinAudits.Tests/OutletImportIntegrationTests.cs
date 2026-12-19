using ClosedXML.Excel;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Infrastructure.Import;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Tests;

/// <summary>Excel outlet import against the restored legacy sandbox (MD-174/175). Cleans up after itself.</summary>
public sealed class OutletImportIntegrationTests
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private const string Tag = "ZZTEST ";

    private sealed class Clock : IClock
    {
        public DateTime UtcNow => DateTime.UtcNow;
        public DateTime Now => DateTime.Now;
    }

    private sealed class User(string id) : ICurrentUser
    {
        public bool IsAuthenticated => true;
        public string UserId => id;
        public string UserName => "test";
        public bool IsInRole(string role) => true;
        public Task<long?> GetEmployeeIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
        public Task<long?> GetCustomerIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
    }

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    [Fact]
    public async Task Import_checks_rows_and_saves_only_valid_ones()
    {
        if (!await CanConnectAsync()) return;
        await CleanupAsync();
        var ct = CancellationToken.None;

        // Reference data from the sandbox
        string userId, typeName, district, ambiguous, ambiguousRegion, existingName, existingDistrict, chainName;
        await using (var cn = new SqlConnection(Cs))
        {
            await cn.OpenAsync();
            async Task<string> One(string sql) => (string)(await new SqlCommand(sql, cn).ExecuteScalarAsync())!;
            userId = await One("SELECT Id FROM AspNetUsers WHERE UserName = 'dev.admin'");
            typeName = await One("SELECT TOP 1 outletTypeName FROM outletTypes ORDER BY outletTypeId");
            district = await One("SELECT TOP 1 districtName FROM districts GROUP BY districtName HAVING COUNT(*) = 1 ORDER BY districtName");
            ambiguous = await One("SELECT TOP 1 districtName FROM districts GROUP BY districtName HAVING COUNT(*) > 1 ORDER BY districtName");
            ambiguousRegion = await One($"SELECT TOP 1 r.regionName FROM districts d JOIN regions r ON r.regionId = d.regionId WHERE d.districtName = N'{ambiguous}' ORDER BY d.districtId");
            existingName = await One("SELECT TOP 1 o.outletName FROM outlets o ORDER BY o.outletId");
            existingDistrict = await One("SELECT TOP 1 d.districtName FROM outlets o JOIN districts d ON d.districtId = o.districtId ORDER BY o.outletId");
            chainName = await One("SELECT TOP 1 chainName FROM chains WHERE chainId > 0 ORDER BY chainId");
        }

        // Chain, Name, NameEN, Address, Type, Tel, Fax, Contact, ContactTel, ContactEmail, District, Region, Grade, Remarks
        string?[][] data =
        [
            [chainName, Tag + "ماركت 1", "Market 1", "شارع 1", typeName, "0123", null, "أحمد", null, "a@b.com", district, null, "b", null], // ok
            [null, Tag + "ماركت 2", null, null, typeName, null, null, null, null, null, ambiguous, ambiguousRegion, null, "ملاحظة"],      // ok (region)
            [null, Tag + "ماركت 3", null, null, typeName, null, null, null, null, null, ambiguous, null, null, null],                    // ambiguous
            [null, Tag + "ماركت 4", null, null, null, null, null, null, null, null, district, null, null, null],                        // no type
            [null, Tag + "ماركت 5", null, null, typeName, null, null, null, null, null, "حي غير موجود", null, null, null],             // unknown district
            ["سلسلة غير موجودة", Tag + "ماركت 6", null, null, typeName, null, null, null, null, null, district, null, "E", null],   // chain + grade
            [null, existingName, null, null, typeName, null, null, null, null, null, existingDistrict, null, null, null],               // exists
            [chainName, Tag + "ماركت 1", null, null, typeName, null, null, null, null, null, district, null, null, null],              // dup in file
            [null, Tag + "ماركت 7", "عربي", null, typeName, null, null, null, null, "not-an-email", district, null, null, null],     // EN + email
        ];
        using var file = Workbook(data);

        // ---------------- check only: nothing saved
        await using (var db = NewContext())
        {
            var result = await new OutletImportService(db, new User(userId), new Clock()).ImportAsync(file, commit: false, ct);
            Assert.Equal(9, result.TotalRows);
            Assert.Equal(2, result.ValidRows);
            Assert.Equal(0, result.Imported);
            Assert.Equal([4, 5, 6, 7, 8, 9, 10], result.Issues.Select(i => i.RowNumber));
            Assert.Contains(result.Issues.Single(i => i.RowNumber == 4).Problems, p => p.Contains("several regions"));
            Assert.Contains(result.Issues.Single(i => i.RowNumber == 5).Problems, p => p.Contains("Type is required"));
            Assert.Equal(2, result.Issues.Single(i => i.RowNumber == 7).Problems.Count); // chain + grade
            Assert.Contains(result.Issues.Single(i => i.RowNumber == 8).Problems, p => p.Contains("already exists"));
            Assert.Contains(result.Issues.Single(i => i.RowNumber == 9).Problems, p => p.Contains("more than once"));
            Assert.Equal(2, result.Issues.Single(i => i.RowNumber == 10).Problems.Count);
            Assert.NotNull(result.IssuesFileBase64);
            using var issues = new XLWorkbook(new MemoryStream(Convert.FromBase64String(result.IssuesFileBase64!)));
            Assert.Equal(8, issues.Worksheet(1).LastRowUsed()!.RowNumber()); // header + 7 rejected rows
        }
        Assert.Equal(0, await CountAsync());

        // ---------------- commit: the two valid rows are saved (MD-175)
        file.Position = 0;
        await using (var db = NewContext())
        {
            var result = await new OutletImportService(db, new User(userId), new Clock()).ImportAsync(file, commit: true, ct);
            Assert.Equal(2, result.Imported);
        }
        await using (var db = NewContext())
        {
            var saved = await db.Outlets.AsNoTracking().Where(o => o.OutletName.StartsWith(Tag)).OrderBy(o => o.OutletName).ToListAsync(ct);
            Assert.Equal(2, saved.Count);
            Assert.All(saved, o =>
            {
                Assert.Equal(userId, o.CreatorUserId);
                Assert.True(o.IsActive);
                Assert.Null(o.CoordLat);
                Assert.NotNull(o.CreationDate);
            });
            Assert.NotNull(saved[0].ChainId);
            Assert.Equal("B", saved[0].Grade);
            Assert.Null(saved[1].ChainId); // no chain → NULL, not the −1 DB default
            Assert.Equal("A", saved[1].Grade);
        }
        await CleanupAsync();
    }

    [Fact]
    public async Task Import_refuses_a_sheet_without_the_required_columns()
    {
        if (!await CanConnectAsync()) return;
        using var wb = new XLWorkbook();
        var ws = wb.AddWorksheet("x");
        ws.Cell(1, 1).Value = "Name";
        ws.Cell(2, 1).Value = "x";
        using var ms = new MemoryStream();
        wb.SaveAs(ms);
        ms.Position = 0;
        await using var db = NewContext();
        var e = await Assert.ThrowsAsync<RequestValidationException>(() => new OutletImportService(db, new User("x"), new Clock()).ImportAsync(ms, false, default));
        Assert.Contains("Type", e.Errors["file"][0]);
    }

    private static MemoryStream Workbook(string?[][] data)
    {
        using var wb = new XLWorkbook();
        var ws = wb.AddWorksheet("Outlets");
        for (var c = 0; c < OutletImportService.Columns.Length; c++) ws.Cell(1, c + 1).Value = OutletImportService.Columns[c];
        for (var r = 0; r < data.Length; r++)
            for (var c = 0; c < data[r].Length; c++)
                if (data[r][c] is { } v) ws.Cell(r + 2, c + 1).Value = v;
        var ms = new MemoryStream();
        wb.SaveAs(ms);
        ms.Position = 0;
        return ms;
    }

    private static KinAuditsDbContext NewContext() => new(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);

    private static async Task<int> CountAsync()
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        return (int)(await new SqlCommand($"SELECT COUNT(*) FROM outlets WHERE outletName LIKE N'{Tag}%'", cn).ExecuteScalarAsync())!;
    }

    private static async Task CleanupAsync()
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        await new SqlCommand($"DELETE FROM outlets WHERE outletName LIKE N'{Tag}%'", cn).ExecuteNonQueryAsync();
    }
}
