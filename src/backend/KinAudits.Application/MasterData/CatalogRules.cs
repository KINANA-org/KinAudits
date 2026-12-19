using System.Globalization;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.MasterData;

/// <summary>Catalogue side-effects carried over from the legacy stored procedures (docs/business-rules/02, 05).</summary>
public static class CatalogRules
{
    /// <summary>
    /// MD-112 (BE_Product_UpdateNames) naming, used for creation as well so every product has one format:
    ///   productName   = brand + ' - ' + category + ' ' + packSize + unitLetters + ' ' + packType
    ///   productNameEN = same with the EN columns
    ///   productAlias  = brandEN + ' - ' + packSize + unitLettersEN
    /// SQL CAST(float AS varchar) prints e.g. 250 / 1.5, which "G" formatting reproduces.
    /// </summary>
    public static async Task RegenerateProductNamesAsync(IAppDbContext db, IQueryable<Product> products, CancellationToken ct)
    {
        var list = await products.Include(p => p.Brand).Include(p => p.Category)
            .Include(p => p.Pack).ThenInclude(p => p.SizeUnit)
            .Include(p => p.Pack).ThenInclude(p => p.PackType)
            .ToListAsync(ct);
        foreach (var p in list) ApplyName(p, p.Brand, p.Category, p.Pack, p.Pack.SizeUnit, p.Pack.PackType);
    }

    public static void ApplyName(Product p, Brand brand, Category category, Pack pack, PackSizeUnit unit, PackType type)
    {
        var size = pack.PackSize.ToString("G", CultureInfo.InvariantCulture);
        p.ProductName = $"{brand.BrandName} - {category.CategoryName} {size}{unit.SizeUnitLetters} {type.PackTypeName}";
        p.ProductNameEn = $"{brand.BrandNameEn} - {category.CategoryNameEn} {size}{unit.SizeUnitLettersEn} {type.PackTypeNameEn}";
        p.ProductAlias = $"{brand.BrandNameEn} - {size}{unit.SizeUnitLettersEn}";
    }

    /// <summary>MD-092/093: a new manufacturer is linked to every survey-1 question, and to cooler (survey 2) questions when it provides coolers.</summary>
    public static async Task LinkManufacturerQuestionsAsync(IAppDbContext db, Manufacturer m, CancellationToken ct)
    {
        var surveys = m.IsProvideCoolers ? new[] { SurveyIds.ManufacturerSurvey, SurveyIds.CoolerSurvey } : [SurveyIds.ManufacturerSurvey];
        var questionIds = await db.Set<SurveysQuestion>().Where(s => surveys.Contains(s.SurveyId)).Select(s => s.QuestionId).Distinct().ToListAsync(ct);
        var existing = await db.Set<ManufacturersQuestion>().Where(x => x.ManufacturerId == m.ManufacturerId).Select(x => x.QuestionId).ToListAsync(ct);
        foreach (var q in questionIds.Except(existing))
            db.Set<ManufacturersQuestion>().Add(new ManufacturersQuestion { ManufacturerId = m.ManufacturerId, QuestionId = q, IsActive = true });
    }

    /// <summary>MD-102: a new brand is linked to every survey-3 question.</summary>
    public static async Task LinkBrandQuestionsAsync(IAppDbContext db, Brand b, CancellationToken ct)
    {
        var questionIds = await db.Set<SurveysQuestion>().Where(s => s.SurveyId == SurveyIds.BrandSurvey).Select(s => s.QuestionId).Distinct().ToListAsync(ct);
        var existing = await db.Set<BrandsQuestion>().Where(x => x.BrandId == b.BrandId).Select(x => x.QuestionId).ToListAsync(ct);
        foreach (var q in questionIds.Except(existing))
            db.Set<BrandsQuestion>().Add(new BrandsQuestion { BrandId = b.BrandId, QuestionId = q, IsActive = true });
    }

    /// <summary>MD-124: a new product is linked to every survey-4 question.</summary>
    public static async Task LinkProductQuestionsAsync(IAppDbContext db, Product p, CancellationToken ct)
    {
        var questionIds = await db.Set<SurveysQuestion>().Where(s => s.SurveyId == SurveyIds.ProductSurvey).Select(s => s.QuestionId).Distinct().ToListAsync(ct);
        var existing = await db.Set<ProductsQuestion>().Where(x => x.ProductId == p.ProductId).Select(x => x.QuestionId).ToListAsync(ct);
        foreach (var q in questionIds.Except(existing))
            db.Set<ProductsQuestion>().Add(new ProductsQuestion { ProductId = p.ProductId, QuestionId = q, IsActive = true });
    }

    /// <summary>MD-141: roundedSize = packSize × unit.unitValue.</summary>
    public static async Task ComputeRoundedSizeAsync(IAppDbContext db, Pack pack, CancellationToken ct)
    {
        var unitValue = await db.Set<PackSizeUnit>().Where(u => u.SizeUnitId == pack.SizeUnitId).Select(u => (long?)u.UnitValue).FirstOrDefaultAsync(ct)
            ?? throw new RequestValidationException(new Dictionary<string, string[]> { ["sizeUnitId"] = ["Unknown size unit."] });
        pack.RoundedSize = pack.PackSize * unitValue;
    }

    /// <summary>MD-167: a new outlet inherits the segments configured for its outlet type.</summary>
    public static async Task AssignOutletSegmentsAsync(IAppDbContext db, Outlet outlet, CancellationToken ct)
    {
        if (outlet.OutletTypeId is not { } typeId) return;
        var segments = await db.Set<Segment>().Where(s => s.OutletTypes.Any(t => t.OutletTypeId == typeId)).ToListAsync(ct);
        await db.Set<Outlet>().Entry(outlet).Collection(o => o.Segments).LoadAsync(ct);
        foreach (var s in segments.Where(s => outlet.Segments.All(x => x.SegmentId != s.SegmentId))) outlet.Segments.Add(s);
    }
}
