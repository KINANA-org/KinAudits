using System.Text.Json;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.MasterData;
using KinAudits.Domain.Entities;
using KinAudits.Infrastructure.Persistence;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>Runs the master-data engine against the restored legacy sandbox; cleans up what it creates.</summary>
public sealed class MasterDataIntegrationTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private static KinAuditsDbContext NewContext() => new(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    private static MasterDataService Service(KinAuditsDbContext db, string userId = "") => new(db, new AdminUser(userId), new Clock());

    private static Dictionary<string, JsonElement> Body(object o) =>
        JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(JsonSerializer.Serialize(o))!;

    private static MasterQuery Q(string? search = null, string status = "all", Dictionary<string, string>? f = null) =>
        new(new PageRequest(1, 10, search), status, f ?? new());

    [Fact]
    public async Task Every_entity_lists_gets_and_looks_up()
    {
        if (!await CanConnectAsync()) return;
        foreach (var meta in MasterDefinitions.All.Select(e => e.Meta))
        {
            await using var db = NewContext();
            var svc = Service(db);
            var page = await svc.ListAsync(meta.Key, Q(), CancellationToken.None);
            var lookup = await svc.LookupAsync(meta.Key, null, false, CancellationToken.None);
            if (page.Items.Count > 0)
            {
                var id = Convert.ToInt64(page.Items[0][meta.IdField]);
                var form = await svc.GetAsync(meta.Key, id, CancellationToken.None);
                Assert.Equal(id, Convert.ToInt64(form[meta.IdField]));
            }
            output.WriteLine($"{meta.Key}: {page.Total} rows, {lookup.Count} lookup items");
        }
    }

    [Fact]
    public async Task Create_update_delete_cycle_applies_legacy_rules()
    {
        if (!await CanConnectAsync()) return;
        var tag = Guid.NewGuid().ToString("N")[..6];
        var ct = CancellationToken.None;
        await using var db = NewContext();
        var userId = await db.Users.Select(u => u.Id).FirstAsync();
        var svc = Service(db, userId);
        var created = new List<(string entity, long id)>();
        try
        {
            // geography + duplicate rule (MD-023)
            var city = await svc.CreateAsync("cities", Body(new { cityName = "مدينة" + tag, cityNameEn = "City" + tag }), ct);
            created.Add(("cities", city));
            var dup = await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateAsync("cities", Body(new { cityName = "مدينة" + tag, cityNameEn = "Other" + tag }), ct));
            Assert.True(dup.Errors.ContainsKey("cityName"));

            var region = await svc.CreateAsync("regions", Body(new { cityId = city, regionName = " حي" + tag + " ", regionNameEn = "Region" + tag }), ct);
            created.Add(("regions", region));
            Assert.Equal("حي" + tag, (await svc.GetAsync("regions", region, ct))["regionName"]); // trimmed
            var district = await svc.CreateAsync("districts", Body(new { regionId = region, districtName = "منطقة" + tag, districtNameEn = "District" + tag }), ct);
            created.Add(("districts", district));
            var districtForm = await svc.GetAsync("districts", district, ct);
            Assert.Equal(city, Convert.ToInt64(districtForm["cityId"])); // virtual cascade parent

            // cascade lookup + filters
            Assert.Contains(await svc.LookupAsync("regions", city, false, ct), r => r.Id == region);
            var filtered = await svc.ListAsync("districts", Q(f: new() { ["cityId"] = city.ToString() }), ct);
            Assert.Equal(1, filtered.Total);

            // outlet: unique per district (MD-161), creator, segments of outlet type (MD-167)
            var outletType = await db.Set<OutletType>().OrderByDescending(t => t.Segments.Count).Select(t => t.OutletTypeId).FirstAsync();
            var typeSegments = await db.Set<OutletType>().Where(t => t.OutletTypeId == outletType).SelectMany(t => t.Segments).CountAsync();
            var outlet = await svc.CreateAsync("outlets", Body(new { outletName = "منفذ" + tag, outletNameEn = "Outlet" + tag, outletTypeId = outletType, districtId = district, outletAddress = "x", coordLat = 30.0444, coordLong = 31.2357 }), ct);
            created.Add(("outlets", outlet));
            var o = await db.Set<Outlet>().Include(x => x.Segments).AsNoTracking().FirstAsync(x => x.OutletId == outlet);
            Assert.Equal(userId, o.CreatorUserId);
            Assert.Equal(30.0444, o.CoordLat);
            Assert.Equal(typeSegments, o.Segments.Count);

            // manufacturer → brand → product: question links and generated names
            var manufacturer = await svc.CreateAsync("manufacturers", Body(new { manufacturerName = "مصنع" + tag, manufacturerNameEn = "Maker" + tag }), ct);
            created.Add(("manufacturers", manufacturer));
            Assert.True(await db.Set<ManufacturersQuestion>().AnyAsync(x => x.ManufacturerId == manufacturer));

            var category = await db.Set<Category>().Include(c => c.Classification).FirstAsync(c => c.IsActive);
            var brand = await svc.CreateAsync("brands", Body(new { manufacturerId = manufacturer, segmentId = category.Classification.SegmentId, brandName = "ماركة" + tag, brandNameEn = "Brand" + tag }), ct);
            created.Add(("brands", brand));
            Assert.True(await db.Set<BrandsQuestion>().AnyAsync(x => x.BrandId == brand));

            var pack = await db.Set<Pack>().Include(p => p.SizeUnit).Include(p => p.PackType).FirstAsync(p => p.IsActive);
            var product = await svc.CreateAsync("products", Body(new { brandId = brand, categoryId = category.CategoryId, packId = pack.PackId }), ct);
            created.Add(("products", product));
            var p = await db.Set<Product>().AsNoTracking().FirstAsync(x => x.ProductId == product);
            Assert.StartsWith("ماركة" + tag + " - " + category.CategoryName + " ", p.ProductName);
            Assert.EndsWith(pack.SizeUnit.SizeUnitLetters + " " + pack.PackType.PackTypeName, p.ProductName);
            Assert.True(await db.Set<ProductsQuestion>().AnyAsync(x => x.ProductId == product));
            await Assert.ThrowsAsync<RequestValidationException>(() =>
                svc.CreateAsync("products", Body(new { brandId = brand, categoryId = category.CategoryId, packId = pack.PackId }), ct)); // MD-123

            // brand rename regenerates its product names (MD-111)
            await svc.UpdateAsync("brands", brand, Body(new { manufacturerId = manufacturer, segmentId = category.Classification.SegmentId, brandName = "ماركة2" + tag, brandNameEn = "Brand2" + tag, isActive = true }), ct);
            db.ChangeTracker.Clear();
            Assert.StartsWith("ماركة2" + tag + " - ", (await db.Set<Product>().AsNoTracking().FirstAsync(x => x.ProductId == product)).ProductName);

            // toggle + status filter
            await svc.SetActiveAsync("cities", city, false, ct);
            Assert.Equal(1, (await svc.ListAsync("cities", Q("City" + tag, "inactive"), ct)).Total);
            Assert.Equal(0, (await svc.ListAsync("cities", Q("City" + tag, "active"), ct)).Total);

            // delete blocked by references (MD-010/025)
            await Assert.ThrowsAsync<ConflictException>(() => svc.DeleteAsync("cities", city, ct));
            output.WriteLine("create/update/delete cycle OK");
        }
        finally
        {
            created.Reverse();
            foreach (var (entity, id) in created)
            {
                await using var clean = NewContext();
                if (entity == "products") await clean.Set<ProductsQuestion>().Where(x => x.ProductId == id).ExecuteDeleteAsync();
                if (entity == "brands") await clean.Set<BrandsQuestion>().Where(x => x.BrandId == id).ExecuteDeleteAsync();
                if (entity == "manufacturers") await clean.Set<ManufacturersQuestion>().Where(x => x.ManufacturerId == id).ExecuteDeleteAsync();
                if (entity == "outlets") await clean.Database.ExecuteSqlInterpolatedAsync($"DELETE FROM outletsSegments WHERE outletId = {id}");
                try { await Service(clean).DeleteAsync(entity, id, ct); } catch (Exception e) { output.WriteLine($"cleanup {entity} {id}: {e.Message}"); }
            }
        }
    }

    private sealed class AdminUser(string id) : ICurrentUser
    {
        public bool IsAuthenticated => true;
        public string UserId => id;
        public string UserName => "test";
        public bool IsInRole(string role) => true;
        public Task<long?> GetEmployeeIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
        public Task<long?> GetCustomerIdAsync(CancellationToken ct = default) => Task.FromResult<long?>(null);
    }

    private sealed class Clock : IClock
    {
        public DateTime UtcNow => DateTime.UtcNow;
        public DateTime Now => DateTime.Now;
    }
}
