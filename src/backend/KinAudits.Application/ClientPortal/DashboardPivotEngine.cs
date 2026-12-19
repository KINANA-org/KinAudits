using System.Globalization;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.ClientPortal;

/// <summary>Inputs of one pivot after scoping. <c>CampaignIds</c> = null means every campaign (admin, RPT-008).</summary>
public record PivotQuery(
    IReadOnlyCollection<long>? CampaignIds, LocationMode Location, long? CityId,
    DateTime? From, DateTime? ToExclusive,
    long? CategoryId = null, long? PackUseId = null, string? Doors = null,
    CalculationMethod Calculation = CalculationMethod.Percentage);

/// <summary>
/// The four dashboard pivots of the client portal, ported from the CWS_* procedures (RPT-023, RPT-030..036).
/// Shared rules: a location row needs at least one completed visit (statusId 3) in the date window and campaigns;
/// a column (manufacturer or product) appears for a location when it is in the scope of one of the campaigns of those
/// visits and has the report's question; the denominator is the number of distinct outlets with completed visits.
/// Deliberate fixes (each changes nothing on the 2017 data, see the parity tests):
/// numerators also count completed visits only (D-20); an answer is counted once even when its visit is linked to
/// several campaigns (D-22); numeric answers are parsed as decimals (D-24); a campaign list works for every pivot (D-04).
/// </summary>
public sealed class DashboardPivotEngine(IAppDbContext db)
{
    private sealed record VisitRow(long VisitId, long OutletId, long CampaignId, long CityId, long RegionId);

    private const long AllLocationsId = -111;

    public async Task<PivotResult> AvailabilityAsync(PivotQuery q, IReadOnlyCollection<long> questionIds, CancellationToken ct)
    {
        var (rows, outletCount, names) = await ScopeAsync(q, ct);
        if (rows.Count == 0) return Empty("availability", "percent", null);

        // Products in the scope of the visits' campaigns (with a campaign question) that have one of the report questions.
        var campaignIds = rows.Select(r => r.CampaignId).Distinct().ToList();
        var scope = await db.Set<CampaignsProduct>()
            .Where(cp => campaignIds.Contains(cp.CampaignId) && cp.CampaignsProductsQuestions.Any()
                         && cp.Product.ProductsQuestions.Any(pq => questionIds.Contains(pq.QuestionId))
                         && (q.CategoryId == null || cp.Product.CategoryId == q.CategoryId)
                         && (q.PackUseId == null || cp.Product.Pack.PackUseId == q.PackUseId))
            .Select(cp => new { cp.CampaignId, cp.ProductId })
            .Distinct().ToListAsync(ct);
        var productIds = scope.Select(s => s.ProductId).Distinct().ToList();

        var products = await db.Set<Product>().Where(p => productIds.Contains(p.ProductId))
            .Select(p => new
            {
                p.ProductId, p.Pack.PackSize, p.Pack.RoundedSize, p.Pack.PackTypeId,
                UnitEn = p.Pack.SizeUnit.SizeUnitLettersEn, Unit = p.Pack.SizeUnit.SizeUnitLetters,
                TypeEn = p.Pack.PackType.PackTypeNameEn, Type = p.Pack.PackType.PackTypeName,
                ManEn = p.Brand.Manufacturer.ManufacturerNameEn, Man = p.Brand.Manufacturer.ManufacturerName,
                BrandEn = p.Brand.BrandNameEn, Brand = p.Brand.BrandName,
            }).ToListAsync(ct);

        // TotalShelfs: distinct outlets with a "Yes" for the product on any report question.
        var visitIds = rows.Select(r => r.VisitId).Distinct().ToList();
        var yes = await (from ps in db.Set<ProductsSurvey>()
                         join pq in db.Set<ProductsQuestion>() on ps.SurveyQuestionId equals pq.SurveyQuestionId
                         where visitIds.Contains(ps.VisitId) && questionIds.Contains(pq.QuestionId)
                               && productIds.Contains(pq.ProductId) && ps.AnswerEn == "Yes"
                         select new { ps.VisitId, pq.ProductId }).Distinct().ToListAsync(ct);

        var locationOf = VisitLocations(rows, q.Location);
        var outletOf = rows.GroupBy(r => r.VisitId).ToDictionary(g => g.Key, g => g.First().OutletId);
        var shelves = yes.GroupBy(y => (Loc: locationOf[y.VisitId], y.ProductId))
            .ToDictionary(g => g.Key, g => g.Select(y => outletOf[y.VisitId]).Distinct().Count());

        var byCampaign = scope.ToLookup(s => s.CampaignId, s => s.ProductId);
        var ordered = products.OrderBy(p => p.RoundedSize).ThenBy(p => p.PackTypeId).ThenBy(p => p.ProductId).ToList();

        var result = new List<PivotRow>();
        foreach (var loc in outletCount.Keys.Order())
        {
            var inScope = rows.Where(r => Key(r, q.Location) == loc).Select(r => r.CampaignId).Distinct()
                .SelectMany(c => byCampaign[c]).ToHashSet();
            if (inScope.Count == 0) continue;
            var values = new Dictionary<long, decimal?>();
            foreach (var p in ordered.Where(p => inScope.Contains(p.ProductId)))
                values[p.ProductId] = Percent(shelves.GetValueOrDefault((loc, p.ProductId)), outletCount[loc]);
            result.Add(Row(loc, names, outletCount[loc], values));
        }

        var used = result.SelectMany(r => r.Values.Keys).ToHashSet();
        var columns = ordered.Where(p => used.Contains(p.ProductId)).Select(p => new PivotColumn(p.ProductId,
            [$"{SqlFloat(p.PackSize)} {p.UnitEn}", p.TypeEn, Fallback(p.ManEn, p.Man), p.BrandEn],
            [$"{SqlFloat(p.PackSize)} {p.Unit}", p.Type, p.Man, p.Brand])).ToList();
        return new PivotResult("availability", "percent", null, columns, result);
    }

    public Task<PivotResult> CoolersAsync(PivotQuery q, CancellationToken ct) =>
        ManufacturerPivotAsync(q, DashboardReports.CoolerQuestionId, "coolers", ct);

    /// <summary>TopShop grid: YesNo pivot, or NumVal pivot when the question is numeric (RPT-029).</summary>
    public async Task<PivotResult> TopShopAsync(PivotQuery q, long questionId, CancellationToken ct)
    {
        var numeric = await db.Set<Question>().AnyAsync(x => x.QuestionId == questionId && x.QuestionTypeId == SurveyIds.TypeNumeric, ct);
        return await ManufacturerPivotAsync(q, questionId, numeric ? "numval" : "yesno", ct);
    }

    private async Task<PivotResult> ManufacturerPivotAsync(PivotQuery q, long questionId, string kind, CancellationToken ct)
    {
        var template = kind == "coolers" ? "coolers" : "topshop";
        var valueKind = kind switch
        {
            "coolers" => "count",
            "numval" => q.Calculation == CalculationMethod.Percentage ? "percent" : "sum",
            _ => q.Calculation == CalculationMethod.Percentage ? "percent" : "count",
        };
        var questionText = await db.Set<Question>().Where(x => x.QuestionId == questionId).Select(x => x.QuestionTextEn).FirstOrDefaultAsync(ct);

        var (rows, outletCount, names) = await ScopeAsync(q, ct);
        if (rows.Count == 0) return Empty(template, valueKind, questionText);

        var visitIds = rows.Select(r => r.VisitId).Distinct().ToList();
        var answers = await (from ms in db.Set<ManufacturersSurvey>()
                             join mq in db.Set<ManufacturersQuestion>() on ms.SurveyQuestionId equals mq.SurveyQuestionId
                             where visitIds.Contains(ms.VisitId) && mq.QuestionId == questionId
                             select new { ms.SurveyAnswerId, ms.VisitId, mq.ManufacturerId, ms.AnswerEn }).ToListAsync(ct);

        // Coolers: a visit only opens a row when it has at least one cooler answer (RPT-034).
        var rowVisits = rows;
        if (kind == "coolers")
        {
            var withCooler = (await db.Set<ManufacturersSurvey>().Where(ms => visitIds.Contains(ms.VisitId) && ms.IsCoolerAnswer)
                .Select(ms => ms.VisitId).Distinct().ToListAsync(ct)).ToHashSet();
            rowVisits = rows.Where(r => withCooler.Contains(r.VisitId)).ToList();
        }

        var campaignIds = rowVisits.Select(r => r.CampaignId).Distinct().ToList();
        var scope = await db.Set<CampaignsManufacturer>()
            .Where(cm => campaignIds.Contains(cm.CampaignId) && cm.CampaignsManufacturersQuestions.Any()
                         && cm.Manufacturer.ManufacturersQuestions.Any(mq => mq.QuestionId == questionId))
            .Select(cm => new { cm.CampaignId, cm.ManufacturerId, cm.Manufacturer.ManufacturerName, cm.Manufacturer.ManufacturerNameEn })
            .Distinct().ToListAsync(ct);
        var byCampaign = scope.ToLookup(s => s.CampaignId, s => s.ManufacturerId);
        var manufacturers = scope.GroupBy(s => s.ManufacturerId).Select(g => g.First()).OrderBy(m => m.ManufacturerId).ToList();

        var locationOf = VisitLocations(rows, q.Location);
        var outletOf = rows.GroupBy(r => r.VisitId).ToDictionary(g => g.Key, g => g.First().OutletId);

        Dictionary<(long Loc, long Man), int> distinctOutlets(Func<string, bool> match) => answers.Where(a => match(a.AnswerEn))
            .GroupBy(a => (locationOf[a.VisitId], a.ManufacturerId))
            .ToDictionary(g => g.Key, g => g.Select(a => outletOf[a.VisitId]).Distinct().Count());

        var yesCounts = kind == "yesno" ? distinctOutlets(IsYes) : [];
        var doorCounts = kind == "coolers" ? distinctOutlets(a => Same(a, q.Doors)) : [];
        var sums = new Dictionary<(long Loc, long Man), decimal>();
        var totals = new Dictionary<long, decimal>();
        if (kind == "numval")
        {
            foreach (var a in answers.DistinctBy(a => a.SurveyAnswerId))
            {
                if (!decimal.TryParse(a.AnswerEn?.Trim(), NumberStyles.Number, CultureInfo.InvariantCulture, out var v)) continue;
                var loc = locationOf[a.VisitId];
                sums[(loc, a.ManufacturerId)] = sums.GetValueOrDefault((loc, a.ManufacturerId)) + v;
                totals[loc] = totals.GetValueOrDefault(loc) + v;
            }
        }

        var result = new List<PivotRow>();
        foreach (var loc in rowVisits.Select(r => Key(r, q.Location)).Distinct().Order())
        {
            var inScope = rowVisits.Where(r => Key(r, q.Location) == loc).Select(r => r.CampaignId).Distinct()
                .SelectMany(c => byCampaign[c]).ToHashSet();
            if (inScope.Count == 0) continue;
            var values = new Dictionary<long, decimal?>();
            foreach (var m in manufacturers.Where(m => inScope.Contains(m.ManufacturerId)))
            {
                var key = (loc, m.ManufacturerId);
                values[m.ManufacturerId] = kind switch
                {
                    "coolers" => doorCounts.GetValueOrDefault(key),
                    "yesno" => q.Calculation == CalculationMethod.Percentage
                        ? Percent(yesCounts.GetValueOrDefault(key), outletCount[loc])
                        : yesCounts.GetValueOrDefault(key),
                    _ => NumVal(sums.TryGetValue(key, out var s) ? s : null, totals.TryGetValue(loc, out var t) ? t : null, q.Calculation),
                };
            }
            result.Add(Row(loc, names, kind == "coolers" ? null : outletCount[loc], values));
        }

        var used = result.SelectMany(r => r.Values.Keys).ToHashSet();
        var columns = manufacturers.Where(m => used.Contains(m.ManufacturerId))
            .Select(m => new PivotColumn(m.ManufacturerId, [Fallback(m.ManufacturerNameEn, m.ManufacturerName)], [m.ManufacturerName])).ToList();
        return new PivotResult(template, valueKind, questionText, columns, result);
    }

    /// <summary>
    /// Completed visits in the window, campaigns and location, one row per (visit, campaign) link,
    /// and the denominator per location: distinct outlets (RPT-031 OutletCount).
    /// </summary>
    private async Task<(List<VisitRow> Rows, Dictionary<long, int> OutletCount, Dictionary<long, (string Ar, string En)> Names)> ScopeAsync(PivotQuery q, CancellationToken ct)
    {
        var query = from cv in db.Set<CampaignsVisit>()
                    join vd in db.Set<VisitDetail>() on cv.VisitId equals vd.VisitId
                    where vd.StatusId == SurveyIds.VisitCompleted
                    select new { cv, vd, cv.Visit.OutletId, cv.Visit.Outlet.District.RegionId, cv.Visit.Outlet.District.Region.CityId };
        if (q.CampaignIds is { } ids) query = query.Where(x => ids.Contains(x.cv.CampaignId));
        if (q.From is { } from) query = query.Where(x => x.vd.EndTime >= from);
        if (q.ToExclusive is { } to) query = query.Where(x => x.vd.EndTime < to);
        if (q.Location == LocationMode.City) query = query.Where(x => x.CityId == q.CityId);

        var rows = await query.Select(x => new VisitRow(x.cv.VisitId, x.OutletId, x.cv.CampaignId, x.CityId, x.RegionId)).ToListAsync(ct);

        var outletCount = rows.GroupBy(r => Key(r, q.Location)).ToDictionary(g => g.Key, g => g.Select(r => r.OutletId).Distinct().Count());
        Dictionary<long, (string, string)> names = q.Location switch
        {
            LocationMode.All => new() { [AllLocationsId] = ("الكل", "ALL") },
            LocationMode.Cities => await db.Set<City>().Where(c => outletCount.Keys.Contains(c.CityId))
                .ToDictionaryAsync(c => c.CityId, c => (c.CityName, c.CityNameEn), ct),
            _ => await db.Set<Region>().Where(r => outletCount.Keys.Contains(r.RegionId))
                .ToDictionaryAsync(r => r.RegionId, r => (r.RegionName, r.RegionNameEn), ct),
        };
        return (rows, outletCount, names);
    }

    private static long Key(VisitRow r, LocationMode mode) => mode switch
    {
        LocationMode.All => AllLocationsId,
        LocationMode.Cities => r.CityId,
        _ => r.RegionId,
    };

    private static Dictionary<long, long> VisitLocations(List<VisitRow> rows, LocationMode mode) =>
        rows.GroupBy(r => r.VisitId).ToDictionary(g => g.Key, g => Key(g.First(), mode));

    private static PivotRow Row(long loc, Dictionary<long, (string Ar, string En)> names, int? outlets, Dictionary<long, decimal?> values)
    {
        var (ar, en) = names.TryGetValue(loc, out var n) ? n : ("", "");
        return new PivotRow(loc, ar, en, outlets, values);
    }

    private static PivotResult Empty(string template, string kind, string? question) => new(template, kind, question, [], []);

    /// <summary>ROUND(a / b, 2) * 100, as the legacy procedures compute it.</summary>
    private static decimal? Percent(int a, int b) => b == 0 ? null : (decimal)Math.Round((double)a / b, 2, MidpointRounding.AwayFromZero) * 100;

    /// <summary>RPT-036: share of the location's total; 0 when the total is empty or zero; NA when the manufacturer has no answers.</summary>
    private static decimal? NumVal(decimal? sum, decimal? total, CalculationMethod calc)
    {
        if (calc == CalculationMethod.Number) return sum;
        if (total is not > 0) return 0;
        if (sum is null) return null;
        return Math.Round(sum.Value / total.Value, 2, MidpointRounding.AwayFromZero) * 100;
    }

    // SQL Server compares with a case- and trailing-space-insensitive collation.
    private static bool IsYes(string? answer) => Same(answer, "Yes");
    private static bool Same(string? a, string? b) => string.Equals(a?.TrimEnd(), b?.TrimEnd(), StringComparison.OrdinalIgnoreCase);

    private static string Fallback(string? en, string ar) => string.IsNullOrEmpty(en) ? ar : en;

    /// <summary>CAST(float AS nvarchar): up to 6 significant digits, no trailing zeros.</summary>
    private static string SqlFloat(double v) => v.ToString("0.#####", CultureInfo.InvariantCulture);
}
