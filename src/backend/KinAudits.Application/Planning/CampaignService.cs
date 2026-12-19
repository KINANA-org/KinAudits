using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Options;
using KinAudits.Application.Common;
using KinAudits.Application.FieldSurvey;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.Planning;

/// <summary>
/// Port of the campaign wizard (AddCampaign.aspx + BE_Campaign*/BE_reportSets*/BE_periods* procedures).
/// Rule ids: docs/business-rules/03-planning-campaigns-executions.md. Every multi-row change is one transaction (D-04).
/// </summary>
public sealed class CampaignService(IAppDbContext db, IOptions<MobileOptions> limits) : ICampaignService
{
    private const string DupAr = "الاسم بالعربية مسجل من قبل", DupEn = "الاسم بالإنجليزية مسجل من قبل";

    // ================================================================== campaigns

    public async Task<IReadOnlyList<CampaignListItem>> ListAsync(long? dealId, string? search, string status, CancellationToken ct)
    {
        var q = db.Set<Campaign>().AsNoTracking();
        if (dealId is { } d) q = q.Where(c => c.DealId == d);
        if (status == "active") q = q.Where(c => c.IsActive);
        else if (status == "inactive") q = q.Where(c => !c.IsActive);
        if (!string.IsNullOrWhiteSpace(search))
        {
            var s = search.Trim();
            var en = TextSearch.FitsVarchar(s);
            q = q.Where(c => c.CampaignName.Contains(s) || (en && c.CampaignNameEn.Contains(s)) || c.Deal.DealName.Contains(s) || c.Deal.Customer.CustomerName.Contains(s));
        }
        return await q.OrderByDescending(c => c.CampaignId).Select(c => new CampaignListItem(
            c.CampaignId, c.CampaignName, c.CampaignNameEn, c.DealId, c.Deal.DealName, c.Deal.DealNameEn, c.Deal.Customer.CustomerName,
            c.IsConfigured, c.IsActive, c.CampaignsDistricts.Count, c.CampaignsManufacturers.Count,
            c.ReportSets.Count(r => r.IsActive), c.CampaignsVisits.Count)).ToListAsync(ct);
    }

    public async Task<CampaignDetail> GetAsync(long campaignId, CancellationToken ct)
    {
        var c = await db.Set<Campaign>().AsNoTracking().Include(x => x.Deal)
            .FirstOrDefaultAsync(x => x.CampaignId == campaignId, ct) ?? throw new NotFoundException("Campaign", campaignId);

        var reportSets = await db.Set<ReportSet>().AsNoTracking()
            .Where(r => r.CampaignId == campaignId && r.IsActive) // PLN-060
            .OrderByDescending(r => r.ReportSetId)
            .Select(r => new
            {
                r.ReportSetId, r.SurveyId, r.SurveyReport.ReportId, r.SurveyReport.Report.ReportName, r.SurveyReport.Report.ReportNameEn, r.ReportSetName, r.ReportSetNameEn,
                r.ChainId, r.OutletTypeId, r.Answer, r.CalculationMethodId, r.PresentationFormId, r.GroupedBy, r.HeaderGroupedBy, r.HeaderNotes,
                Manufacturers = r.CampaignsManufacturersQuestions.Select(x => x.CampaignManufacturer.ManufacturerId).Distinct().ToList(),
                Brands = r.CampaignsBrandsQuestions.Select(x => x.CampaignBrand.BrandId).Distinct().ToList(),
                Products = r.CampaignsProductsQuestions.Select(x => x.CampaignProduct.ProductId).Distinct().ToList(),
                Links = r.CampaignsManufacturersQuestions.Count + r.CampaignsBrandsQuestions.Count + r.CampaignsProductsQuestions.Count,
            }).ToListAsync(ct);

        var periods = await db.Set<Period>().AsNoTracking().Where(p => p.CampaignId == campaignId).OrderBy(p => p.FromDate)
            .Select(p => new PeriodItem(p.PeriodId, p.PeriodName, p.PeriodNameEn, DateOnly.FromDateTime(p.FromDate), DateOnly.FromDateTime(p.ToDate), p.IsActive,
                db.Set<Execution>().Count(e => e.FromPeriodId == p.PeriodId || e.ToPeriodId == p.PeriodId)))
            .ToListAsync(ct);

        return new CampaignDetail(c.CampaignId, c.DealId, c.Deal.DealName, c.Deal.DealNameEn, c.Deal.CustomerId, c.CampaignName, c.CampaignNameEn,
            c.Remarks, c.IsConfigured, c.IsActive, c.IsPublished, await LoadScopeAsync(campaignId, ct),
            reportSets.Select(r => new ReportSetItem(r.ReportSetId, r.SurveyId, r.ReportId, r.ReportName, r.ReportNameEn, r.ReportSetName, r.ReportSetNameEn,
                r.ChainId, r.OutletTypeId, r.Answer, r.CalculationMethodId, r.PresentationFormId, r.GroupedBy, r.HeaderGroupedBy, r.HeaderNotes,
                r.SurveyId == SurveyIds.ManufacturerSurvey ? r.Manufacturers : r.SurveyId == SurveyIds.BrandSurvey ? r.Brands : r.Products, r.Links)).ToList(),
            periods,
            await db.Set<CampaignsExportFormat>().Where(f => f.CampaignId == campaignId).Select(f => f.ExportFormatId).ToListAsync(ct));
    }

    public async Task<long> CreateAsync(CampaignHeaderRequest r, CancellationToken ct)
    {
        await ValidateHeaderAsync(null, r, ct);
        // PLN-023: new campaign → report scope 1, not published, not configured, active.
        var c = new Campaign
        {
            DealId = r.DealId, CampaignName = r.CampaignName.Trim(), CampaignNameEn = r.CampaignNameEn.Trim(), Remarks = Blank(r.Remarks),
            ReportScopeId = 1, IsPublished = false, PublishNotes = "", IsConfigured = false, IsActive = true,
        };
        db.Set<Campaign>().Add(c);
        await db.SaveChangesAsync(ct);
        return c.CampaignId;
    }

    public async Task UpdateAsync(long campaignId, CampaignHeaderRequest r, CancellationToken ct)
    {
        var c = await FindCampaignAsync(campaignId, ct);
        await ValidateHeaderAsync(campaignId, r, ct);
        // D-05 fix: active / published flags are kept as they are.
        c.DealId = r.DealId;
        c.CampaignName = r.CampaignName.Trim();
        c.CampaignNameEn = r.CampaignNameEn.Trim();
        c.Remarks = Blank(r.Remarks);
        await db.SaveChangesAsync(ct);
    }

    public async Task SetActiveAsync(long campaignId, bool active, CancellationToken ct)
    {
        var c = await FindCampaignAsync(campaignId, ct);
        c.IsActive = active;
        await db.SaveChangesAsync(ct);
    }

    /// <summary>PLN-010: hard delete. Refused while visits are linked (the legacy FK error), so field data is never orphaned.</summary>
    public async Task DeleteAsync(long campaignId, CancellationToken ct)
    {
        var c = await FindCampaignAsync(campaignId, ct);
        if (await db.Set<CampaignsVisit>().AnyAsync(v => v.CampaignId == campaignId, ct))
            throw new ConflictException("لا يمكن حذف حملة مرتبطة بزيارات / The campaign has visits and cannot be deleted.");
        await InTransactionAsync(async () =>
        {
            await db.Set<CampaignsManufacturersQuestion>().Where(x => x.CampaignManufacturer.CampaignId == campaignId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsBrandsQuestion>().Where(x => x.CampaignBrand.CampaignId == campaignId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsProductsQuestion>().Where(x => x.CampaignProduct.CampaignId == campaignId).ExecuteDeleteAsync(ct);
            db.Set<Campaign>().Remove(c);
            try { await db.SaveChangesAsync(ct); }
            catch (DbUpdateException) { throw new ConflictException("تعذر حذف هذا البيان نظرا لارتباطه بعمليات اخري / This campaign is used elsewhere."); }
        }, ct);
    }

    private async Task ValidateHeaderAsync(long? id, CampaignHeaderRequest r, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(r.CampaignName)) errors["campaignName"] = ["الاسم بالعربية مطلوب"];
        if (string.IsNullOrWhiteSpace(r.CampaignNameEn)) errors["campaignNameEn"] = ["English name is required"];
        if (!await db.Set<Deal>().AnyAsync(d => d.DealId == r.DealId, ct)) errors["dealId"] = ["التعاقد مطلوب / Deal is required"];
        if (errors.Count > 0) throw new RequestValidationException(errors);

        // PLN-022: campaign names are unique across all deals.
        var ar = r.CampaignName.Trim();
        var en = r.CampaignNameEn.Trim();
        if (await db.Set<Campaign>().AnyAsync(c => c.CampaignName == ar && c.CampaignId != id, ct))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["campaignName"] = [DupAr] });
        if (await db.Set<Campaign>().AnyAsync(c => c.CampaignNameEn == en && c.CampaignId != id, ct))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["campaignNameEn"] = [DupEn] });
    }

    // ================================================================== scope (tab 1)

    public async Task<ScopeOptions> ScopeOptionsAsync(CancellationToken ct)
    {
        var districts = await db.Set<District>().AsNoTracking().Where(d => d.IsActive)
            .Select(d => new { d.DistrictId, d.DistrictName, d.DistrictNameEn, d.RegionId, d.Region.RegionName, d.Region.RegionNameEn, d.Region.CityId, d.Region.City.CityName, d.Region.City.CityNameEn })
            .ToListAsync(ct);
        var cities = districts.GroupBy(d => (d.CityId, d.CityName, d.CityNameEn)).OrderBy(g => g.Key.CityName)
            .Select(c => new GeoNode(c.Key.CityId, c.Key.CityName, c.Key.CityNameEn,
                c.GroupBy(d => (d.RegionId, d.RegionName, d.RegionNameEn)).OrderBy(g => g.Key.RegionName)
                    .Select(r => new GeoNode(r.Key.RegionId, r.Key.RegionName, r.Key.RegionNameEn,
                        r.OrderBy(d => d.DistrictName).Select(d => new GeoNode(d.DistrictId, d.DistrictName, d.DistrictNameEn, [])).ToList())).ToList())).ToList();

        var products = await db.Set<Product>().AsNoTracking().Where(p => p.IsActive)
            .Select(p => new { p.ProductId, p.ProductName, p.ProductNameEn, p.BrandId, p.Category.CategoryName })
            .ToListAsync(ct);
        var brands = await db.Set<Brand>().AsNoTracking().Where(b => b.IsActive)
            .Select(b => new { b.BrandId, b.BrandName, b.BrandNameEn, b.ManufacturerId }).ToListAsync(ct);
        var manufacturers = await db.Set<Manufacturer>().AsNoTracking().Where(m => m.IsActive) // PLN-026
            .OrderBy(m => m.ManufacturerName).Select(m => new { m.ManufacturerId, m.ManufacturerName, m.ManufacturerNameEn }).ToListAsync(ct);

        var tree = manufacturers.Select(m => new ProductNode(m.ManufacturerId, m.ManufacturerName, m.ManufacturerNameEn,
            brands.Where(b => b.ManufacturerId == m.ManufacturerId).OrderBy(b => b.BrandName)
                .Select(b => new ProductNode(b.BrandId, b.BrandName, b.BrandNameEn,
                    products.Where(p => p.BrandId == b.BrandId).OrderBy(p => p.ProductName)
                        .Select(p => new ProductNode(p.ProductId, p.ProductName ?? "", p.ProductNameEn, [], p.CategoryName)).ToList())).ToList())).ToList();
        return new ScopeOptions(cities, tree);
    }

    private async Task<CampaignScope> LoadScopeAsync(long campaignId, CancellationToken ct) => new(
        await db.Set<CampaignsDistrict>().Where(x => x.CampaignId == campaignId).Select(x => x.DistrictId).ToListAsync(ct),
        await db.Set<CampaignsManufacturer>().Where(x => x.CampaignId == campaignId).Select(x => x.ManufacturerId).ToListAsync(ct),
        await db.Set<CampaignsBrand>().Where(x => x.CampaignId == campaignId).Select(x => x.BrandId).ToListAsync(ct),
        await db.Set<CampaignsProduct>().Where(x => x.CampaignId == campaignId).Select(x => x.ProductId).ToListAsync(ct));

    /// <summary>
    /// Replaces the campaign scope (PLN-024..032) in one transaction:
    /// ≥1 manufacturer; a product brings its brand (PLN-031); brands/products must belong to selected manufacturers/brands
    /// (a removed manufacturer removes its brands and products, PLN-027); removed entities lose their campaign question links (PLN-032);
    /// districts that already have campaign visits are kept (legacy ignored the FK error).
    /// </summary>
    public async Task<ScopeSaveResult> SaveScopeAsync(long campaignId, CampaignScope scope, CancellationToken ct)
    {
        await FindCampaignAsync(campaignId, ct);
        var manufacturerIds = scope.ManufacturerIds.Distinct().ToHashSet();
        if (manufacturerIds.Count == 0)
            throw new RequestValidationException(new Dictionary<string, string[]> { ["manufacturerIds"] = ["يجب اختيار مصنع واحد على الأقل / Select at least one manufacturer"] });

        var products = await db.Set<Product>().Where(p => scope.ProductIds.Contains(p.ProductId))
            .Select(p => new { p.ProductId, p.BrandId, p.Brand.ManufacturerId }).ToListAsync(ct);
        var brandIds = scope.BrandIds.Concat(products.Select(p => p.BrandId)).Distinct().ToList();
        var brandOwners = await db.Set<Brand>().Where(b => brandIds.Contains(b.BrandId)).ToDictionaryAsync(b => b.BrandId, b => b.ManufacturerId, ct);

        var brandSet = brandIds.Where(b => brandOwners.TryGetValue(b, out var m) && manufacturerIds.Contains(m)).ToHashSet();
        var productSet = products.Where(p => brandSet.Contains(p.BrandId)).Select(p => p.ProductId).ToHashSet();
        var districtSet = scope.DistrictIds.Distinct().ToHashSet();
        var kept = new List<long>();

        await InTransactionAsync(async () =>
        {
            // ---- products
            var curProducts = await db.Set<CampaignsProduct>().Where(x => x.CampaignId == campaignId).ToListAsync(ct);
            var removeProducts = curProducts.Where(x => !productSet.Contains(x.ProductId)).ToList();
            var removeProductIds = removeProducts.Select(x => x.CampaignProductId).ToList();
            await db.Set<CampaignsProductsQuestion>().Where(x => removeProductIds.Contains(x.CampaignProductId)).ExecuteDeleteAsync(ct);
            db.Set<CampaignsProduct>().RemoveRange(removeProducts);
            foreach (var id in productSet.Except(curProducts.Select(x => x.ProductId)))
                db.Set<CampaignsProduct>().Add(new CampaignsProduct { CampaignId = campaignId, ProductId = id });

            // ---- brands
            var curBrands = await db.Set<CampaignsBrand>().Where(x => x.CampaignId == campaignId).ToListAsync(ct);
            var removeBrands = curBrands.Where(x => !brandSet.Contains(x.BrandId)).ToList();
            var removeBrandIds = removeBrands.Select(x => x.CampaignBrandId).ToList();
            await db.Set<CampaignsBrandsQuestion>().Where(x => removeBrandIds.Contains(x.CampaignBrandId)).ExecuteDeleteAsync(ct);
            db.Set<CampaignsBrand>().RemoveRange(removeBrands);
            foreach (var id in brandSet.Except(curBrands.Select(x => x.BrandId)))
                db.Set<CampaignsBrand>().Add(new CampaignsBrand { CampaignId = campaignId, BrandId = id });

            // ---- manufacturers
            var curMakers = await db.Set<CampaignsManufacturer>().Where(x => x.CampaignId == campaignId).ToListAsync(ct);
            var removeMakers = curMakers.Where(x => !manufacturerIds.Contains(x.ManufacturerId)).ToList();
            var removeMakerIds = removeMakers.Select(x => x.CampaignManufacturerId).ToList();
            await db.Set<CampaignsManufacturersQuestion>().Where(x => removeMakerIds.Contains(x.CampaignManufacturerId)).ExecuteDeleteAsync(ct);
            db.Set<CampaignsManufacturer>().RemoveRange(removeMakers);
            foreach (var id in manufacturerIds.Except(curMakers.Select(x => x.ManufacturerId)))
                db.Set<CampaignsManufacturer>().Add(new CampaignsManufacturer { CampaignId = campaignId, ManufacturerId = id });

            // ---- districts
            var curDistricts = await db.Set<CampaignsDistrict>().Where(x => x.CampaignId == campaignId)
                .Select(x => new { Row = x, Visited = db.Set<CampaignsVisit>().Any(v => v.CampaignDistrictId == x.CampaignDistrictId) }).ToListAsync(ct);
            foreach (var d in curDistricts.Where(x => !districtSet.Contains(x.Row.DistrictId)))
            {
                if (d.Visited) kept.Add(d.Row.DistrictId);
                else db.Set<CampaignsDistrict>().Remove(d.Row);
            }
            foreach (var id in districtSet.Except(curDistricts.Select(x => x.Row.DistrictId)))
                db.Set<CampaignsDistrict>().Add(new CampaignsDistrict { CampaignId = campaignId, DistrictId = id });

            await db.SaveChangesAsync(ct);
        }, ct);

        return new ScopeSaveResult(await LoadScopeAsync(campaignId, ct), kept);
    }

    // ================================================================== report sets (tab 2)

    public async Task<ReportSetOptions> ReportSetOptionsAsync(long surveyId, CancellationToken ct)
    {
        EnsureSurvey(surveyId);
        // PLN-044 (+D-34): reports linked to the survey; only active ones are offered now.
        var reports = await db.Set<SurveysReport>().AsNoTracking()
            .Where(sr => sr.SurveyId == surveyId && sr.Report.IsActive)
            .OrderByDescending(sr => sr.ReportId)
            .Select(sr => new
            {
                sr.ReportId, sr.Report.ReportName, sr.Report.ReportNameEn, sr.Report.ReportTypeId,
                HasChoices = sr.Report.ReportType.HasAnswerChoices ?? false,
                Questions = sr.Report.ReportsQuestions.Count,
                // PLN-045 / BE_Choices_SelectbyReportId: choices of the report question with the highest id.
                ChoiceListId = sr.Report.ReportsQuestions.OrderByDescending(q => q.QuestionId).Select(q => q.Question.ChoiceListId).FirstOrDefault(),
            }).ToListAsync(ct);
        var listIds = reports.Where(r => r.HasChoices && r.ChoiceListId != null).Select(r => r.ChoiceListId!.Value).Distinct().ToList();
        var choices = await db.Set<Choice>().Where(c => listIds.Contains(c.ChoiceListId)).OrderBy(c => c.ChoiceOrder)
            .Select(c => new { c.ChoiceListId, c.ChoiceId, c.ChoiceText, c.ChoiceTextEn }).ToListAsync(ct);

        var chains = new List<LookupItem>
        {
            new(ChainFilter.AnyChain, "حصري", "Modern trade chains"),
            new(ChainFilter.NoChain, "بدون سلسله", "Outlets without chain"),
        };
        chains.AddRange(await db.Set<Chain>().Where(c => c.ChainId > 0 && c.IsActive).OrderBy(c => c.ChainName)
            .Select(c => new LookupItem(c.ChainId, c.ChainName, c.ChainNameEn)).ToListAsync(ct));

        return new ReportSetOptions(
            reports.Select(r => new ReportOption(r.ReportId, r.ReportName, r.ReportNameEn, r.ReportTypeId, r.HasChoices,
                r.HasChoices ? choices.Where(c => c.ChoiceListId == r.ChoiceListId).Select(c => new LookupItem(c.ChoiceId, c.ChoiceText, c.ChoiceTextEn)).ToList() : [],
                r.Questions)).ToList(),
            await db.Set<CalculationMethod>().Where(m => m.IsActive).Select(m => new LookupItem(m.CalculationMethodId, m.CalculationMethodName, m.CalculationMethodNameEn)).ToListAsync(ct),
            await db.Set<PresentationForm>().Where(p => p.IsActive && p.IsReportForm).OrderBy(p => p.PresentationFormId)
                .Select(p => new LookupItem(p.PresentationFormId, p.PresentationFormName ?? "", p.PresentationFormNameEn)).ToListAsync(ct),
            chains,
            await db.Set<OutletType>().Where(t => t.IsActive).OrderBy(t => t.OutletTypeName).Select(t => new LookupItem(t.OutletTypeId, t.OutletTypeName, t.OutletTypeNameEn)).ToListAsync(ct),
            // PLN-075: export format 3 is hidden in the campaign screen.
            await db.Set<ExportFormat>().Where(f => f.IsActive && f.ExportFormatId != 3).OrderBy(f => f.ExportFormatId)
                .Select(f => new LookupItem(f.ExportFormatId, f.ExportFormatName, f.ExportFormatNameEn)).ToListAsync(ct));
    }

    public async Task<ReportSetSaveResult> SaveReportSetAsync(long campaignId, long? reportSetId, ReportSetRequest r, CancellationToken ct)
    {
        await FindCampaignAsync(campaignId, ct);
        EnsureSurvey(r.SurveyId);

        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(r.ReportSetName)) errors["reportSetName"] = ["الاسم بالعربية مطلوب"];
        if (string.IsNullOrWhiteSpace(r.ReportSetNameEn)) errors["reportSetNameEn"] = ["English name is required"];
        var entityIds = r.EntityIds.Distinct().ToList();
        if (entityIds.Count == 0) errors["entityIds"] = ["يجب اختيار عنصر واحد على الأقل / Select at least one item"]; // PLN-048/049/050
        var surveyReport = await db.Set<SurveysReport>().FirstOrDefaultAsync(sr => sr.SurveyId == r.SurveyId && sr.ReportId == r.ReportId, ct);
        if (surveyReport is null) errors["reportId"] = ["التقرير مطلوب / Report is required"]; // PLN-051
        if (errors.Count > 0) throw new RequestValidationException(errors);

        var nameAr = r.ReportSetName.Trim();
        var nameEn = SanitizeEnglishName(r.ReportSetNameEn.Trim()); // PLN-043
        // PLN-042: names unique within the campaign.
        if (await db.Set<ReportSet>().AnyAsync(x => x.CampaignId == campaignId && x.ReportSetName == nameAr && x.ReportSetId != reportSetId, ct))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["reportSetName"] = [DupAr] });
        if (await db.Set<ReportSet>().AnyAsync(x => x.CampaignId == campaignId && x.ReportSetNameEn == nameEn && x.ReportSetId != reportSetId, ct))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["reportSetNameEn"] = [DupEn] });

        // Entities must be in the campaign scope (the legacy grids only listed scope entities).
        var scopeRows = await ScopeRowsAsync(campaignId, r.SurveyId, ct);
        var outOfScope = entityIds.Where(id => !scopeRows.ContainsKey(id)).ToList();
        if (outOfScope.Count > 0)
            throw new RequestValidationException(new Dictionary<string, string[]> { ["entityIds"] = [$"Items {string.Join(", ", outOfScope)} are not in the campaign scope."] });

        var set = reportSetId is { } rsId
            ? await db.Set<ReportSet>().FirstOrDefaultAsync(x => x.ReportSetId == rsId && x.CampaignId == campaignId, ct) ?? throw new NotFoundException("Report set", rsId)
            : new ReportSet { CampaignId = campaignId, IsActive = true, IsPublished = false };

        set.SurveyId = r.SurveyId;
        set.SurveyReportId = surveyReport!.SurveyReportId;
        set.ReportSetName = nameAr;
        set.ReportSetNameEn = nameEn;
        set.ChainId = r.ChainId is null or ChainFilter.All ? null : r.ChainId; // PLN-046
        set.OutletTypeId = r.OutletTypeId;
        set.HeaderNotes = Blank(r.HeaderNotes);
        set.PresentationFormId = r.PresentationFormId;

        var reportType = await db.Set<Report>().Where(x => x.ReportId == r.ReportId).Select(x => x.ReportType.HasAnswerChoices).FirstAsync(ct);
        set.Answer = reportType == true ? Blank(r.Answer) : null;                    // PLN-045
        set.CalculationMethodId = reportType == true ? r.CalculationMethodId : null;

        await ApplyDerivedParametersAsync(set, r, entityIds, ct);

        var capExceeded = new List<string>();
        await InTransactionAsync(async () =>
        {
            if (reportSetId is null) db.Set<ReportSet>().Add(set);
            await db.SaveChangesAsync(ct);

            // PLN-057: editing rebuilds the question links of this report set.
            await db.Set<CampaignsManufacturersQuestion>().Where(x => x.ReportSetId == set.ReportSetId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsBrandsQuestion>().Where(x => x.ReportSetId == set.ReportSetId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsProductsQuestion>().Where(x => x.ReportSetId == set.ReportSetId).ExecuteDeleteAsync(ct);

            var questions = await db.Set<ReportsQuestion>().Where(q => q.ReportId == r.ReportId)
                .OrderBy(q => q.QuestionOrder).ThenBy(q => q.QuestionId).Select(q => q.QuestionId).ToListAsync(ct);
            var names = await EntityNamesAsync(r.SurveyId, entityIds, ct);
            foreach (var entityId in entityIds)
            foreach (var questionId in questions)
                if (!await LinkQuestionAsync(r.SurveyId, scopeRows[entityId], entityId, set.ReportSetId, questionId, ct))
                    capExceeded.Add(names.GetValueOrDefault(entityId, entityId.ToString()));
            await db.SaveChangesAsync(ct);
        }, ct);

        return new ReportSetSaveResult(set.ReportSetId, capExceeded.Distinct().ToList());
    }

    public async Task DeleteReportSetAsync(long campaignId, long reportSetId, CancellationToken ct)
    {
        var set = await db.Set<ReportSet>().FirstOrDefaultAsync(x => x.ReportSetId == reportSetId && x.CampaignId == campaignId, ct)
                  ?? throw new NotFoundException("Report set", reportSetId);
        await InTransactionAsync(async () =>
        {
            // PLN-058: question links go with the report set.
            await db.Set<CampaignsManufacturersQuestion>().Where(x => x.ReportSetId == reportSetId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsBrandsQuestion>().Where(x => x.ReportSetId == reportSetId).ExecuteDeleteAsync(ct);
            await db.Set<CampaignsProductsQuestion>().Where(x => x.ReportSetId == reportSetId).ExecuteDeleteAsync(ct);
            db.Set<ReportSet>().Remove(set);
            try { await db.SaveChangesAsync(ct); }
            catch (DbUpdateException) { throw new ConflictException("تعذر حذف هذا البيان نظرا لارتباطه بعمليات اخري / This report set has generated reports."); }
        }, ct);
    }

    /// <summary>campaign scope row id (campaignManufacturerId / campaignBrandId / campaignProductId) by entity id.</summary>
    private async Task<Dictionary<long, long>> ScopeRowsAsync(long campaignId, long surveyId, CancellationToken ct) => surveyId switch
    {
        SurveyIds.ManufacturerSurvey => await db.Set<CampaignsManufacturer>().Where(x => x.CampaignId == campaignId).ToDictionaryAsync(x => x.ManufacturerId, x => x.CampaignManufacturerId, ct),
        SurveyIds.BrandSurvey => await db.Set<CampaignsBrand>().Where(x => x.CampaignId == campaignId).ToDictionaryAsync(x => x.BrandId, x => x.CampaignBrandId, ct),
        _ => await db.Set<CampaignsProduct>().Where(x => x.CampaignId == campaignId).ToDictionaryAsync(x => x.ProductId, x => x.CampaignProductId, ct),
    };

    private async Task<Dictionary<long, string>> EntityNamesAsync(long surveyId, List<long> ids, CancellationToken ct) => surveyId switch
    {
        SurveyIds.ManufacturerSurvey => await db.Set<Manufacturer>().Where(x => ids.Contains(x.ManufacturerId)).ToDictionaryAsync(x => x.ManufacturerId, x => x.ManufacturerName, ct),
        SurveyIds.BrandSurvey => await db.Set<Brand>().Where(x => ids.Contains(x.BrandId)).ToDictionaryAsync(x => x.BrandId, x => x.BrandName, ct),
        _ => await db.Set<Product>().Where(x => ids.Contains(x.ProductId)).ToDictionaryAsync(x => x.ProductId, x => x.ProductName ?? "", ct),
    };

    /// <summary>
    /// PLN-052..056: links one report question to one campaign entity.
    /// The master link (manufacturer/brand/product ↔ question) is created or re-activated so the question reaches the mobile survey (PLN-053).
    /// Caps: cooler questions per manufacturer ≤ MaxCoolers (+ question 68 is linked with them), brand questions ≤ MaxBrands,
    /// product questions ≤ MaxProducts — counted including the new question (D-09 fix). Returns false when refused.
    /// </summary>
    private async Task<bool> LinkQuestionAsync(long surveyId, long scopeRowId, long entityId, long reportSetId, long questionId, CancellationToken ct)
    {
        var max = limits.Value;
        switch (surveyId)
        {
            case SurveyIds.ManufacturerSurvey:
            {
                var isCooler = await db.Set<SurveysQuestion>().AnyAsync(s => s.SurveyId == SurveyIds.ManufacturerSurvey && s.QuestionId == questionId && s.IsCoolerQuestion, ct);
                if (isCooler)
                {
                    var linkedCoolers = await LinkedManufacturerQuestionIdsAsync(scopeRowId, coolerOnly: true, ct);
                    linkedCoolers.Add(questionId);
                    if (linkedCoolers.Count > max.MaxCoolers) return false;
                    await LinkManufacturerAsync(scopeRowId, entityId, reportSetId, SurveyIds.QuestionHasCoolers, ct); // PLN-054
                }
                await LinkManufacturerAsync(scopeRowId, entityId, reportSetId, questionId, ct);
                return true;
            }
            case SurveyIds.BrandSurvey:
            {
                var linked = await (from x in db.Set<CampaignsBrandsQuestion>()
                                    join q in db.Set<BrandsQuestion>() on x.SurveyQuestionId equals q.SurveyQuestionId
                                    where x.CampaignBrandId == scopeRowId select q.QuestionId).Distinct().ToListAsync(ct);
                var pending = db.Set<CampaignsBrandsQuestion>().Local.Where(x => x.CampaignBrandId == scopeRowId).Select(x => x.SurveyQuestionId);
                var pendingQ = await db.Set<BrandsQuestion>().Where(q => pending.Contains(q.SurveyQuestionId)).Select(q => q.QuestionId).ToListAsync(ct);
                if (linked.Concat(pendingQ).Append(questionId).Distinct().Count() > max.MaxBrands) return false;

                var master = await db.Set<BrandsQuestion>().FirstOrDefaultAsync(x => x.BrandId == entityId && x.QuestionId == questionId, ct);
                if (master is null) { master = new BrandsQuestion { BrandId = entityId, QuestionId = questionId, IsActive = true }; db.Set<BrandsQuestion>().Add(master); await db.SaveChangesAsync(ct); }
                else master.IsActive = true;
                if (!await db.Set<CampaignsBrandsQuestion>().AnyAsync(x => x.CampaignBrandId == scopeRowId && x.SurveyQuestionId == master.SurveyQuestionId && x.ReportSetId == reportSetId, ct)
                    && !db.Set<CampaignsBrandsQuestion>().Local.Any(x => x.CampaignBrandId == scopeRowId && x.SurveyQuestionId == master.SurveyQuestionId && x.ReportSetId == reportSetId))
                    db.Set<CampaignsBrandsQuestion>().Add(new CampaignsBrandsQuestion { CampaignBrandId = scopeRowId, SurveyQuestionId = master.SurveyQuestionId, ReportSetId = reportSetId });
                await db.SaveChangesAsync(ct);
                return true;
            }
            default:
            {
                var linked = await (from x in db.Set<CampaignsProductsQuestion>()
                                    join q in db.Set<ProductsQuestion>() on x.SurveyQuestionId equals q.SurveyQuestionId
                                    where x.CampaignProductId == scopeRowId select q.QuestionId).Distinct().ToListAsync(ct);
                if (linked.Append(questionId).Distinct().Count() > max.MaxProducts) return false;

                var master = await db.Set<ProductsQuestion>().FirstOrDefaultAsync(x => x.ProductId == entityId && x.QuestionId == questionId, ct);
                if (master is null) { master = new ProductsQuestion { ProductId = entityId, QuestionId = questionId, IsActive = true }; db.Set<ProductsQuestion>().Add(master); await db.SaveChangesAsync(ct); }
                else master.IsActive = true;
                if (!await db.Set<CampaignsProductsQuestion>().AnyAsync(x => x.CampaignProductId == scopeRowId && x.SurveyQuestionId == master.SurveyQuestionId && x.ReportSetId == reportSetId, ct))
                    db.Set<CampaignsProductsQuestion>().Add(new CampaignsProductsQuestion { CampaignProductId = scopeRowId, SurveyQuestionId = master.SurveyQuestionId, ReportSetId = reportSetId });
                await db.SaveChangesAsync(ct);
                return true;
            }
        }
    }

    private async Task<HashSet<long>> LinkedManufacturerQuestionIdsAsync(long campaignManufacturerId, bool coolerOnly, CancellationToken ct) =>
        (await (from x in db.Set<CampaignsManufacturersQuestion>()
                join q in db.Set<ManufacturersQuestion>() on x.SurveyQuestionId equals q.SurveyQuestionId
                join s in db.Set<SurveysQuestion>() on q.QuestionId equals s.QuestionId
                where x.CampaignManufacturerId == campaignManufacturerId && s.SurveyId == SurveyIds.ManufacturerSurvey && (!coolerOnly || s.IsCoolerQuestion)
                select q.QuestionId).Distinct().ToListAsync(ct)).ToHashSet();

    private async Task LinkManufacturerAsync(long campaignManufacturerId, long manufacturerId, long reportSetId, long questionId, CancellationToken ct)
    {
        var master = await db.Set<ManufacturersQuestion>().FirstOrDefaultAsync(x => x.ManufacturerId == manufacturerId && x.QuestionId == questionId, ct);
        if (master is null)
        {
            if (!await db.Set<Question>().AnyAsync(q => q.QuestionId == questionId, ct)) return;
            master = new ManufacturersQuestion { ManufacturerId = manufacturerId, QuestionId = questionId, IsActive = true };
            db.Set<ManufacturersQuestion>().Add(master);
            await db.SaveChangesAsync(ct);
        }
        else master.IsActive = true;
        if (!await db.Set<CampaignsManufacturersQuestion>().AnyAsync(x => x.CampaignManufacturerId == campaignManufacturerId && x.SurveyQuestionId == master.SurveyQuestionId && x.ReportSetId == reportSetId, ct))
            db.Set<CampaignsManufacturersQuestion>().Add(new CampaignsManufacturersQuestion { CampaignManufacturerId = campaignManufacturerId, SurveyQuestionId = master.SurveyQuestionId, ReportSetId = reportSetId });
        await db.SaveChangesAsync(ct);
    }

    /// <summary>PLN-048..050: grouping defaults and the report parameters derived from the selected entities (single value → id, several → NULL).</summary>
    private async Task ApplyDerivedParametersAsync(ReportSet set, ReportSetRequest r, List<long> ids, CancellationToken ct)
    {
        static long? Single(IEnumerable<long?> values) { var v = values.Distinct().ToList(); return v.Count == 1 ? v[0] : null; }
        set.IndustryId = set.SegmentId = set.ClassificationId = set.CategoryId = set.PackUseId = null;
        switch (r.SurveyId)
        {
            case SurveyIds.ManufacturerSurvey:
                set.GroupedBy = 1; set.HeaderGroupedBy = 1;
                break;
            case SurveyIds.BrandSurvey:
                set.GroupedBy = r.GroupedBy is 1 or 3 ? r.GroupedBy : 3;
                set.HeaderGroupedBy = r.HeaderGroupedBy is 1 or 3 ? r.HeaderGroupedBy : 3;
                var b = await db.Set<Brand>().Where(x => ids.Contains(x.BrandId)).Select(x => new { x.SegmentId, IndustryId = (long?)x.Segment!.IndustryId }).ToListAsync(ct);
                set.SegmentId = Single(b.Select(x => x.SegmentId));
                set.IndustryId = Single(b.Select(x => x.IndustryId));
                break;
            default:
                set.GroupedBy = r.GroupedBy is 1 or 3 or 4 ? r.GroupedBy : 4;
                set.HeaderGroupedBy = r.HeaderGroupedBy is 1 or 3 or 4 ? r.HeaderGroupedBy : 3;
                var p = await db.Set<Product>().Where(x => ids.Contains(x.ProductId)).Select(x => new
                {
                    CategoryId = (long?)x.CategoryId, ClassificationId = (long?)x.Category.ClassificationId,
                    SegmentId = (long?)x.Category.Classification.SegmentId, IndustryId = (long?)x.Category.Classification.Segment.IndustryId,
                    PackUseId = (long?)x.Pack.PackUseId,
                }).ToListAsync(ct);
                set.CategoryId = Single(p.Select(x => x.CategoryId));
                set.ClassificationId = Single(p.Select(x => x.ClassificationId));
                set.SegmentId = Single(p.Select(x => x.SegmentId));
                set.IndustryId = Single(p.Select(x => x.IndustryId));
                set.PackUseId = Single(p.Select(x => x.PackUseId));
                break;
        }
    }

    /// <summary>PLN-043: "+" → "Plus", "# % * $ @" → "_" (the English name is used in output file names).</summary>
    public static string SanitizeEnglishName(string name)
    {
        var s = name.Replace("+", "Plus");
        foreach (var ch in "#%*$@") s = s.Replace(ch, '_');
        return s;
    }

    // ================================================================== periods + formats (tab 3)

    public async Task<long> SavePeriodAsync(long campaignId, long? periodId, PeriodRequest r, CancellationToken ct)
    {
        await FindCampaignAsync(campaignId, ct);
        var errors = new Dictionary<string, string[]>();
        if (string.IsNullOrWhiteSpace(r.PeriodName)) errors["periodName"] = ["الاسم بالعربية مطلوب"];
        if (string.IsNullOrWhiteSpace(r.PeriodNameEn)) errors["periodNameEn"] = ["English name is required"];
        if (r.FromDate > r.ToDate) errors["toDate"] = ["تاريخ النهاية يجب أن يكون بعد البداية / End date must be on or after the start date"]; // PLN-070
        if (errors.Count > 0) throw new RequestValidationException(errors);

        var from = r.FromDate.ToDateTime(TimeOnly.MinValue);
        var to = r.ToDate.ToDateTime(TimeOnly.MinValue); // D-06: stored as a date, the end day is inclusive
        // PLN-072 + D-07: any overlap with another period of the campaign is refused.
        if (await db.Set<Period>().AnyAsync(p => p.CampaignId == campaignId && p.PeriodId != periodId && p.FromDate <= to && from <= p.ToDate, ct))
            throw new BusinessRuleException("PLN-072", "لا يمكن إضافة هذه الفترة لتعارضها مع فترة أخرى / This period overlaps another period of the campaign.");

        var period = periodId is { } id
            ? await db.Set<Period>().FirstOrDefaultAsync(p => p.PeriodId == id && p.CampaignId == campaignId, ct) ?? throw new NotFoundException("Period", id)
            : db.Set<Period>().Add(new Period { CampaignId = campaignId, IsPublished = true, IsActive = true }).Entity; // PLN-071
        period.PeriodName = r.PeriodName.Trim();
        period.PeriodNameEn = r.PeriodNameEn.Trim();
        period.FromDate = from;
        period.ToDate = to;
        period.Remarks = Blank(r.Remarks);
        await db.SaveChangesAsync(ct);
        return period.PeriodId;
    }

    /// <summary>PLN-073 + D-08: a period used by executions is not deleted silently with them; the user must delete those executions first.</summary>
    public async Task DeletePeriodAsync(long campaignId, long periodId, CancellationToken ct)
    {
        var p = await db.Set<Period>().FirstOrDefaultAsync(x => x.PeriodId == periodId && x.CampaignId == campaignId, ct) ?? throw new NotFoundException("Period", periodId);
        if (await db.Set<Execution>().AnyAsync(e => e.FromPeriodId == periodId || e.ToPeriodId == periodId, ct))
            throw new ConflictException("الفترة مستخدمة في تنفيذات، احذف التنفيذات أولاً / The period is used by executions; delete them first.");
        db.Set<Period>().Remove(p);
        await db.SaveChangesAsync(ct);
    }

    /// <summary>PLN-061/075/076: needs ≥1 report set and ≥1 export format (the first format is mandatory); marks the campaign configured.</summary>
    public async Task ConfigureAsync(long campaignId, ConfigureRequest r, CancellationToken ct)
    {
        var c = await FindCampaignAsync(campaignId, ct);
        if (!await db.Set<ReportSet>().AnyAsync(x => x.CampaignId == campaignId && x.IsActive, ct))
            throw new BusinessRuleException("PLN-061", "يجب إضافة مجموعة تقارير واحدة على الأقل / Add at least one report set first.");
        var allowed = await db.Set<ExportFormat>().Where(f => f.IsActive && f.ExportFormatId != 3).OrderBy(f => f.ExportFormatId).Select(f => f.ExportFormatId).ToListAsync(ct);
        var formats = r.ExportFormatIds.Where(allowed.Contains).ToHashSet();
        if (allowed.Count > 0) formats.Add(allowed[0]); // the first format is always included
        await InTransactionAsync(async () =>
        {
            await db.Set<CampaignsExportFormat>().Where(f => f.CampaignId == campaignId).ExecuteDeleteAsync(ct);
            foreach (var f in formats) db.Set<CampaignsExportFormat>().Add(new CampaignsExportFormat { CampaignId = campaignId, ExportFormatId = f, IsPublished = false });
            c.IsConfigured = true;
            await db.SaveChangesAsync(ct);
        }, ct);
    }

    // ================================================================== helpers

    private async Task<Campaign> FindCampaignAsync(long id, CancellationToken ct) =>
        await db.Set<Campaign>().FirstOrDefaultAsync(c => c.CampaignId == id, ct) ?? throw new NotFoundException("Campaign", id);

    private static void EnsureSurvey(long surveyId)
    {
        if (surveyId is not (SurveyIds.ManufacturerSurvey or SurveyIds.BrandSurvey or SurveyIds.ProductSurvey))
            throw new RequestValidationException(new Dictionary<string, string[]> { ["surveyId"] = ["surveyId must be 1, 3 or 4."] });
    }

    private static string? Blank(string? s) => string.IsNullOrWhiteSpace(s) ? null : s.Trim();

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
