using System.Data;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>
/// Golden-master parity: the new EF Core survey structure must select exactly the same
/// manufacturers, questions, brands and products as the legacy MOB_* stored procedures.
/// Runs against the restored legacy sandbox (RETAILAUDIT_TEST_DB or the default below);
/// skipped silently when that database is unreachable.
/// </summary>
public sealed class FieldSurveyParityTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    [Fact]
    public async Task Survey_structure_matches_legacy_stored_procedures()
    {
        if (!await CanConnectAsync()) { output.WriteLine("Sandbox DB not available - skipped."); return; }

        var visits = await QueryAsync<long>(
            "SELECT DISTINCT TOP 40 cv.visitId FROM campaignsVisits cv JOIN visits v ON v.visitId = cv.visitId " +
            "JOIN visitDetails d ON d.visitId = v.visitId WHERE v.isActive = 1 ORDER BY cv.visitId DESC", r => r.GetInt64(0));
        Assert.NotEmpty(visits);

        var checkedQuestions = 0;
        foreach (var visitId in visits)
        {
            var employeeId = (await QueryAsync<long>($"SELECT employeeId FROM visits WHERE visitId = {visitId}", r => r.GetInt64(0))).Single();
            await using var db = NewContext();
            var service = new FieldSurveyService(db, new FakeUser(employeeId), new FixedClock(), NullLogger<FieldSurveyService>.Instance, Microsoft.Extensions.Options.Options.Create(new MobileOptions()));
            var actual = await service.GetSurveyStructureAsync(visitId, CancellationToken.None);

            // ---- manufacturers (MOB-061) ----
            var legacyManufacturers = await SpAsync("MOB_ManuSurv_SelectManufacturers", r => r.GetInt64(0), ("@visitId", visitId));
            Assert.Equal(legacyManufacturers.Order(), actual.Manufacturers.Select(m => m.ManufacturerId).Order());

            var survey1 = (await QueryAsync<long>("SELECT questionId FROM surveysQuestions WHERE surveyId = 1", r => r.GetInt64(0))).ToHashSet();
            foreach (var m in actual.Manufacturers)
            {
                // MOB-062 / 063 (+ factory filter: question must be in survey-1 master)
                var legacyQ = (await SpAsync("MOB_ManuSurv_SelectQuestionsByManufacturer", r => (q: r.GetInt64(0), sq: r.GetInt64(1)),
                    ("@manufacturerId", m.ManufacturerId), ("@visitId", visitId))).Where(x => survey1.Contains(x.q)).Select(x => x.sq);
                var legacyC = (await SpAsync("MOB_ManuSurv_SelectCoolersQuestionsByManufacturer", r => (q: r.GetInt64(0), sq: r.GetInt64(1)),
                    ("@manufacturerId", m.ManufacturerId), ("@visitId", visitId))).Where(x => survey1.Contains(x.q)).Select(x => x.sq);
                Assert.Equal(legacyQ.Distinct().Order(), m.ManufacturersQuestions.Select(q => q.SurveyQuestionId).Order());
                Assert.Equal(legacyC.Distinct().Order(), m.CoolersQuestions.Select(q => q.SurveyQuestionId).Order());
                checkedQuestions += m.ManufacturersQuestions.Count + m.CoolersQuestions.Count;
            }

            // ---- brands / products (MOB-067..072), compared as sets of surveyQuestionIds ----
            var legacyIndustries = await SpAsync("MOB_ProdSurv_SelectIndustries", r => r.GetInt64(0), ("@visitId", visitId));
            var legacyBrandQ = new HashSet<long>();
            var legacyProductQ = new HashSet<long>();
            if (legacyIndustries.Count > 0)
            {
                var segments = await SpAsync("MOB_ProdSurv_SelectSegments", r => r.GetInt64(0), ("@visitId", visitId));
                foreach (var seg in segments.Distinct())
                foreach (var brandId in (await SpAsync("MOB_ProdSurv_SelectBrandsBySegment", r => r.GetInt64(0), ("@segmentId", seg), ("@visitId", visitId))).Distinct())
                {
                    foreach (var sq in await SpAsync("MOB_ProdSurv_SelectBrandsQuestionsByBrand", r => r.GetInt64(1), ("@brandId", brandId), ("@visitId", visitId)))
                        legacyBrandQ.Add(sq);
                    foreach (var productId in (await SpAsync("MOB_ProdSurv_SelectProductsByBrand", r => r.GetInt64(0), ("@brandId", brandId), ("@visitId", visitId))).Distinct())
                    foreach (var sq in await SpAsync("MOB_ProdSurv_SelectQuestionsByProduct", r => r.GetInt64(1), ("@productId", productId), ("@visitId", visitId)))
                        legacyProductQ.Add(sq);
                }
            }
            var brands = actual.Industries.SelectMany(i => i.Segments).SelectMany(s => s.Brands).ToList();
            Assert.Equal(legacyBrandQ.Order(), brands.SelectMany(b => b.BrandsQuestions).Select(q => q.SurveyQuestionId).Distinct().Order());
            Assert.Equal(legacyProductQ.Order(), brands.SelectMany(b => b.Products).SelectMany(p => p.ProductsQuestions).Select(q => q.SurveyQuestionId).Distinct().Order());
            checkedQuestions += legacyBrandQ.Count + legacyProductQ.Count;
        }
        output.WriteLine($"Compared {visits.Count} visits, {checkedQuestions} survey questions: identical.");
    }

    // ------------------------------------------------------------------ helpers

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

    private static async Task<List<T>> SpAsync<T>(string sp, Func<SqlDataReader, T> map, params (string name, object value)[] args)
    {
        await using var c = new SqlConnection(Cs);
        await c.OpenAsync();
        await using var cmd = new SqlCommand(sp, c) { CommandType = CommandType.StoredProcedure };
        foreach (var (n, v) in args) cmd.Parameters.AddWithValue(n, v);
        await using var r = await cmd.ExecuteReaderAsync();
        var list = new List<T>();
        while (await r.ReadAsync()) list.Add(map(r));
        return list;
    }

    private sealed class FakeUser(long employeeId) : ICurrentUser
    {
        public bool IsAuthenticated => true;
        public string UserId => "test";
        public string UserName => "test";
        public bool IsInRole(string role) => false;
        public Task<long?> GetEmployeeIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(employeeId);
        public Task<long?> GetCustomerIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
    }

    private sealed class FixedClock : IClock
    {
        public DateTime UtcNow => DateTime.UtcNow;
        public DateTime Now => DateTime.Now;
    }
}
