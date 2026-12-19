using System.Globalization;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using KinAudits.Application.Common;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.FieldSurvey;

/// <summary>
/// Port of the legacy MobileService.asmx + VisitsSummary/ManufacturerSurvey/ProductSurvey/SurveyResults
/// factories. Rule ids refer to docs/business-rules/01-mobile-field-survey.md.
///
/// Intent kept, defects fixed (see "D-xx" in that document):
///  * the caller is identified by a signed JWT, and every visitId is checked against the caller (MOB-140);
///  * answers are validated server-side and written in ONE transaction (MOB-130/131/132);
///  * resubmissions are idempotent via SubmissionId (replaces the remarks counter, MOB-135/138);
///  * cooler answers are keyed by cooler number (D-12 in MOB-127).
/// </summary>
public sealed class FieldSurveyService(IAppDbContext db, ICurrentUser me, IClock clock, ILogger<FieldSurveyService> log, Microsoft.Extensions.Options.IOptions<MobileOptions> limits) : IFieldSurveyService
{

    // ------------------------------------------------------------------ visit plan

    public async Task<VisitPlanResponse> GetVisitPlanAsync(CancellationToken ct)
    {
        var employeeId = await RequireEmployeeAsync(ct); // MOB-029
        var now = clock.Now;
        long month = now.Month, year = now.Year;

        // MOB-030: active visits of the employee, in the current schedule month/year, with a visitDetails row
        // whose status exists and is not "completed".
        var current = db.Set<Visit>().Where(v => v.EmployeeId == employeeId && v.IsActive
            && v.Schedule.MonthNo == month && v.Schedule.Year == year && v.VisitDetail != null);

        // MOB-035 counters
        var total = await current.CountAsync(ct);
        var eligible = current.Where(v => v.VisitDetail!.StatusId != null && v.VisitDetail.Status != null
                                          && v.VisitDetail.StatusId != SurveyIds.VisitCompleted);
        var remaining = await eligible.CountAsync(ct);

        var rows = await eligible.Select(v => new
        {
            v.VisitId, v.OutletId, v.VisitFreqNo, v.AssignedDate, v.DeadlineDate,
            v.Outlet.OutletName, v.Outlet.OutletAddress, v.Outlet.OutletImagePath, v.Outlet.CoordLat, v.Outlet.CoordLong,
            ChainId = v.Outlet.ChainId ?? 0,                          // MOB-033: ISNULL(chainId,0)
            ChainName = v.Outlet.Chain != null ? v.Outlet.Chain.ChainName : "---", // ISNULL(chainName,'---')
            v.Outlet.OutletTypeId,
            OutletTypeName = v.Outlet.OutletType != null ? v.Outlet.OutletType.OutletTypeName : null,
            v.Outlet.DistrictId, v.Outlet.District.DistrictName, v.Outlet.District.DistrictNameEn,
            v.Outlet.District.RegionId, v.Outlet.District.Region.RegionName, v.Outlet.District.Region.RegionNameEn,
            v.Outlet.District.Region.CityId, v.Outlet.District.Region.City.CityName, v.Outlet.District.Region.City.CityNameEn,
        }).ToListAsync(ct);

        // MOB-031: City → Region → District → Outlet → Visit; a parent exists only if it has eligible visits.
        // Legacy order was unspecified (MOB-032); names give a stable order, visits by frequency then date.
        var cities = rows.GroupBy(r => (r.CityId, r.CityName, r.CityNameEn)).OrderBy(g => g.Key.CityName)
            .Select(c => new PlanCity(c.Key.CityId, c.Key.CityName, c.Key.CityNameEn,
                c.GroupBy(r => (r.RegionId, r.RegionName, r.RegionNameEn)).OrderBy(g => g.Key.RegionName)
                .Select(r => new PlanRegion(r.Key.RegionId, r.Key.RegionName, r.Key.RegionNameEn,
                    r.GroupBy(x => (x.DistrictId, x.DistrictName, x.DistrictNameEn)).OrderBy(g => g.Key.DistrictName)
                    .Select(d => new PlanDistrict(d.Key.DistrictId, d.Key.DistrictName, d.Key.DistrictNameEn,
                        d.GroupBy(x => x.OutletId).Select(o =>
                        {
                            var f = o.First();
                            return new PlanOutlet(f.OutletId, f.OutletName, f.OutletAddress, f.OutletImagePath,
                                f.ChainId, f.ChainName, f.OutletTypeId, f.OutletTypeName, f.CoordLat, f.CoordLong,
                                o.OrderBy(x => x.VisitFreqNo).ThenBy(x => x.AssignedDate)
                                 .Select(x => new PlanVisit(x.VisitId, x.OutletId, x.VisitFreqNo, x.AssignedDate, x.DeadlineDate)).ToList());
                        }).OrderBy(o => o.OutletName).ToList())).ToList())).ToList())).ToList();

        return new VisitPlanResponse(new VisitCounters(total, remaining), cities);
    }

    // ------------------------------------------------------------------ start visit

    public async Task StartVisitAsync(long visitId, StartVisitRequest request, CancellationToken ct)
    {
        var details = await LoadOwnedVisitDetailsAsync(visitId, ct);

        // MOB-049/050: start time and GPS are (re)stamped each time the questionnaire opens; status unchanged.
        // Fix: never touch a completed visit.
        if (details.StatusId == SurveyIds.VisitCompleted)
            throw new BusinessRuleException("MOB-050", "This visit has already been completed.");

        details.StartTime = clock.Now;
        details.StartLatitude = request.Latitude;
        details.StartLongitude = request.Longitude;
        await db.SaveChangesAsync(ct);
    }

    // ------------------------------------------------------------------ survey structure

    public async Task<SurveyStructureResponse> GetSurveyStructureAsync(long visitId, CancellationToken ct)
    {
        await LoadOwnedVisitDetailsAsync(visitId, ct);

        var campaignIds = db.Set<CampaignsVisit>().Where(cv => cv.VisitId == visitId).Select(cv => cv.CampaignId);

        var manufacturers = await BuildManufacturersAsync(visitId, campaignIds, ct);
        var industries = await BuildProductTreeAsync(campaignIds, ct);

        return new SurveyStructureResponse(visitId, manufacturers, industries,
            new SurveyLimits(limits.Value.MaxCoolers, limits.Value.MaxProducts, limits.Value.MaxBrands));
    }

    private async Task<List<SurveyManufacturer>> BuildManufacturersAsync(long visitId, IQueryable<long> campaignIds, CancellationToken ct)
    {
        // Campaign-manufacturer links of this visit that carry at least one question (MOB-061).
        var visitCampaignManufacturers = db.Set<CampaignsManufacturer>()
            .Where(cm => campaignIds.Contains(cm.CampaignId)
                         && db.Set<CampaignsManufacturersQuestion>().Any(q => q.CampaignManufacturerId == cm.CampaignManufacturerId));

        var manufacturers = await db.Set<Manufacturer>()
            .Where(m => m.IsActive && visitCampaignManufacturers.Any(cm => cm.ManufacturerId == m.ManufacturerId))
            .OrderBy(m => m.ManufacturerName)
            .Select(m => new { m.ManufacturerId, m.ManufacturerName, m.ManufacturerNameEn, m.LogoImgPath, m.IsProvideCoolers })
            .ToListAsync(ct);
        if (manufacturers.Count == 0) return [];

        var ids = manufacturers.Select(m => m.ManufacturerId).ToList();

        // Selected (manufacturer, surveyQuestionId) pairs for this visit's campaigns.
        var selectedSurveyQuestionIds = db.Set<CampaignsManufacturersQuestion>()
            .Where(q => visitCampaignManufacturers.Any(cm => cm.CampaignManufacturerId == q.CampaignManufacturerId))
            .Select(q => q.SurveyQuestionId);

        // Questions that belong to the manufacturer survey master (MOB-059/062/063: emitted only if present in survey 1).
        var survey1QuestionIds = db.Set<SurveysQuestion>().Where(s => s.SurveyId == SurveyIds.ManufacturerSurvey).Select(s => s.QuestionId);

        var rows = await (
            from mq in db.Set<ManufacturersQuestion>()
            join sq in db.Set<SurveysQuestion>() on mq.QuestionId equals sq.QuestionId
            where ids.Contains(mq.ManufacturerId) && mq.IsActive
                  && selectedSurveyQuestionIds.Contains(mq.SurveyQuestionId)
                  && survey1QuestionIds.Contains(mq.QuestionId)
                  // MOB-062: non-cooler rows come from survey 1; MOB-063: cooler rows from any survey flagged isCoolerQuestion.
                  && ((!sq.IsCoolerQuestion && sq.SurveyId == SurveyIds.ManufacturerSurvey) || sq.IsCoolerQuestion)
            select new { mq.ManufacturerId, mq.SurveyQuestionId, mq.QuestionId, sq.QuestionOrder, sq.IsCoolerQuestion })
            .Distinct().ToListAsync(ct);

        var questions = await LoadQuestionsAsync(rows.Select(r => r.QuestionId), ct);

        return manufacturers.Select(m =>
        {
            SurveyQuestion[] Pick(bool cooler) => rows
                .Where(r => r.ManufacturerId == m.ManufacturerId && r.IsCoolerQuestion == cooler)
                .GroupBy(r => r.SurveyQuestionId).Select(g => g.OrderBy(x => x.QuestionOrder).First())
                .OrderBy(r => r.QuestionOrder)
                .Select(r => questions[r.QuestionId] with { SurveyQuestionId = r.SurveyQuestionId })
                .ToArray();

            // MOB-065: a manufacturer is returned even with no questions after filtering.
            // MOB-066: legacy sent an empty logoPath (column-name mismatch); the real path is returned now.
            return new SurveyManufacturer(m.ManufacturerId, m.ManufacturerName, m.ManufacturerNameEn, m.LogoImgPath,
                m.IsProvideCoolers, Pick(false), Pick(true));
        }).ToList();
    }

    private async Task<List<SurveyIndustry>> BuildProductTreeAsync(IQueryable<long> campaignIds, CancellationToken ct)
    {
        // Product / brand selected in the visit campaigns through at least one question (MOB-068/069).
        var campaignProducts = db.Set<CampaignsProduct>().Where(cp => campaignIds.Contains(cp.CampaignId)
            && db.Set<CampaignsProductsQuestion>().Any(q => q.CampaignProductId == cp.CampaignProductId));
        var campaignBrands = db.Set<CampaignsBrand>().Where(cb => campaignIds.Contains(cb.CampaignId)
            && db.Set<CampaignsBrandsQuestion>().Any(q => q.CampaignBrandId == cb.CampaignBrandId));

        var tree = await db.Set<Product>()
            .Where(p => campaignProducts.Any(cp => cp.ProductId == p.ProductId) || campaignBrands.Any(cb => cb.BrandId == p.BrandId))
            .Where(p => p.Category.Classification.Segment.Industry.IsActive
                        && p.Category.Classification.Segment.IsActive
                        && p.Brand.IsActive)
            .Select(p => new
            {
                p.Category.Classification.Segment.IndustryId,
                p.Category.Classification.Segment.Industry.IndustryName,
                p.Category.Classification.Segment.Industry.IndustryNameEn,
                p.Category.Classification.SegmentId,
                p.Category.Classification.Segment.SegmentName,
                p.Category.Classification.Segment.SegmentNameEn,
                p.BrandId, p.Brand.BrandName, p.Brand.BrandNameEn,
            })
            .Distinct().ToListAsync(ct);
        if (tree.Count == 0) return [];

        var brandIds = tree.Select(t => t.BrandId).Distinct().ToList();
        var surveyQuestionIdsForBrands = db.Set<CampaignsBrandsQuestion>()
            .Where(q => campaignBrands.Any(cb => cb.CampaignBrandId == q.CampaignBrandId)).Select(q => q.SurveyQuestionId);

        // MOB-070: brand questions (survey 3) selected in the visit campaign.
        var brandQuestionRows = await (
            from bq in db.Set<BrandsQuestion>()
            join sq in db.Set<SurveysQuestion>() on bq.QuestionId equals sq.QuestionId
            where brandIds.Contains(bq.BrandId) && bq.IsActive && sq.SurveyId == SurveyIds.BrandSurvey
                  && surveyQuestionIdsForBrands.Contains(bq.SurveyQuestionId)
            select new { bq.BrandId, bq.SurveyQuestionId, bq.QuestionId, sq.QuestionOrder }).Distinct().ToListAsync(ct);

        // MOB-071: active products of the brand having ≥1 product question selected for the visit through that product.
        var selectedProductQuestions =
            from cpq in db.Set<CampaignsProductsQuestion>()
            join cp in campaignProducts on cpq.CampaignProductId equals cp.CampaignProductId
            select new { cp.ProductId, cpq.SurveyQuestionId };

        var productQuestionRows = await (
            from pq in db.Set<ProductsQuestion>()
            join sq in db.Set<SurveysQuestion>() on pq.QuestionId equals sq.QuestionId
            join p in db.Set<Product>() on pq.ProductId equals p.ProductId
            where brandIds.Contains(p.BrandId) && p.IsActive && pq.IsActive && sq.SurveyId == SurveyIds.ProductSurvey
                  && selectedProductQuestions.Any(s => s.SurveyQuestionId == pq.SurveyQuestionId && s.ProductId == p.ProductId)
            select new
            {
                p.ProductId, p.ProductName, p.BrandId, p.CategoryId, p.Category.CategoryName,
                p.Category.Classification.SegmentId,
                p.Pack.PackSize, p.Pack.RoundedSize, p.Pack.SizeUnit.SizeUnitLetters, p.Pack.PackType.PackTypeName,
                pq.SurveyQuestionId, pq.QuestionId, sq.QuestionOrder,
            }).Distinct().ToListAsync(ct);

        var questions = await LoadQuestionsAsync(
            brandQuestionRows.Select(r => r.QuestionId).Concat(productQuestionRows.Select(r => r.QuestionId)), ct);

        SurveyQuestion Q(long questionId, long surveyQuestionId) => questions[questionId] with { SurveyQuestionId = surveyQuestionId };

        var industries = new List<SurveyIndustry>();
        foreach (var ind in tree.GroupBy(t => (t.IndustryId, t.IndustryName, t.IndustryNameEn)).OrderBy(g => g.Key.IndustryName))
        {
            var segments = new List<SurveySegment>();
            foreach (var seg in ind.GroupBy(t => (t.SegmentId, t.SegmentName, t.SegmentNameEn)).OrderBy(g => g.Key.SegmentName))
            {
                var brands = new List<SurveyBrand>();
                foreach (var b in seg.GroupBy(t => (t.BrandId, t.BrandName, t.BrandNameEn)).OrderBy(g => g.Key.BrandName))
                {
                    var bQuestions = brandQuestionRows.Where(r => r.BrandId == b.Key.BrandId)
                        .OrderBy(r => r.QuestionOrder).DistinctBy(r => r.SurveyQuestionId)
                        .Select(r => Q(r.QuestionId, r.SurveyQuestionId)).ToList();

                    // MOB-075 fix: products are listed under their own segment only (legacy repeated them under every segment of the brand).
                    var products = productQuestionRows.Where(r => r.BrandId == b.Key.BrandId && r.SegmentId == seg.Key.SegmentId)
                        .GroupBy(r => r.ProductId)
                        .Select(g =>
                        {
                            var f = g.First();
                            return new
                            {
                                f.CategoryName, f.RoundedSize,
                                Product = new SurveyProduct(f.ProductId, f.ProductName, f.CategoryId, f.CategoryName,
                                    // MOB-073: "packSize unitLetters packTypeName"
                                    $"{f.PackSize.ToString(CultureInfo.InvariantCulture)} {f.SizeUnitLetters} {f.PackTypeName}",
                                    g.OrderBy(r => r.QuestionOrder).DistinctBy(r => r.SurveyQuestionId)
                                     .Select(r => Q(r.QuestionId, r.SurveyQuestionId)).ToList()),
                            };
                        })
                        .Where(x => x.Product.ProductsQuestions.Count > 0)          // MOB-067: product needs ≥1 question
                        .OrderBy(x => x.CategoryName).ThenBy(x => x.RoundedSize)       // MOB-071 order
                        .Select(x => x.Product).ToList();

                    if (products.Count > 0 || bQuestions.Count > 0)                    // MOB-067: brand needs products or questions
                        brands.Add(new SurveyBrand(b.Key.BrandId, b.Key.BrandName, b.Key.BrandNameEn, bQuestions, products));
                }
                if (brands.Count > 0) segments.Add(new SurveySegment(seg.Key.SegmentId, seg.Key.SegmentName, seg.Key.SegmentNameEn, brands));
            }
            if (segments.Count > 0) industries.Add(new SurveyIndustry(ind.Key.IndustryId, ind.Key.IndustryName, ind.Key.IndustryNameEn, segments));
        }
        return industries;
    }

    /// <summary>MOB-059/060: question master with choices for MCQ questions only (ordered by choiceOrder).</summary>
    private async Task<Dictionary<long, SurveyQuestion>> LoadQuestionsAsync(IEnumerable<long> questionIds, CancellationToken ct)
    {
        var ids = questionIds.Distinct().ToList();
        var qs = await db.Set<Question>().Where(q => ids.Contains(q.QuestionId))
            .Select(q => new { q.QuestionId, q.DependQuestionId, q.QuestionShortText, q.QuestionTextEn, q.QuestionTypeId, q.ChoiceListId })
            .ToListAsync(ct);

        var listIds = qs.Where(q => q.QuestionTypeId == SurveyIds.TypeMcq && q.ChoiceListId != null).Select(q => q.ChoiceListId!.Value).Distinct().ToList();
        var choices = await db.Set<Choice>().Where(c => listIds.Contains(c.ChoiceListId))
            .OrderBy(c => c.ChoiceOrder)
            .Select(c => new { c.ChoiceListId, c.ChoiceId, c.ChoiceText, c.ChoiceTextEn }).ToListAsync(ct);

        return qs.ToDictionary(q => q.QuestionId, q => new SurveyQuestion(0, q.QuestionId, q.DependQuestionId ?? 0,
            q.QuestionShortText, q.QuestionTextEn, q.QuestionTypeId,
            q.QuestionTypeId == SurveyIds.TypeMcq
                ? choices.Where(c => c.ChoiceListId == q.ChoiceListId).Select(c => new SurveyChoice(c.ChoiceId, c.ChoiceText, c.ChoiceTextEn)).ToList()
                : []));
    }

    // ------------------------------------------------------------------ submission

    public async Task<SubmitVisitResponse> SubmitVisitAsync(long visitId, SubmitVisitRequest request, CancellationToken ct)
    {
        var employeeId = await RequireEmployeeAsync(ct);
        var details = await LoadOwnedVisitDetailsAsync(visitId, ct);

        // Idempotent resend: the device keeps retrying the same SubmissionId until it gets an answer (MOB-118/122).
        var existing = await db.Set<SurveySubmission>().AsNoTracking().FirstOrDefaultAsync(s => s.SubmissionId == request.SubmissionId, ct);
        if (existing is not null)
        {
            if (existing.VisitId != visitId) throw new ConflictException("Submission id belongs to another visit.");
            return new SubmitVisitResponse(existing.ResultStatus, AlreadyProcessed: true);
        }

        await ValidateAnswersAsync(visitId, request, ct);

        var strategy = db.Database.CreateExecutionStrategy();
        await strategy.ExecuteAsync(async () =>
        {
            await using var tx = await db.Database.BeginTransactionAsync(ct);

            // MOB-125/126/128: write order manufacturers → coolers → brands → products; upsert, last write wins.
            await UpsertManufacturerAnswersAsync(visitId, request.ManufacturersAnswers, ct);
            await UpsertCoolerAnswersAsync(visitId, request.CoolersAnswers, ct);
            await UpsertAsync(db.Set<BrandsSurvey>(), visitId, request.BrandsAnswers,
                (s, a) => s.SurveyQuestionId == a.Id,
                a => new BrandsSurvey { SurveyQuestionId = a.Id, VisitId = visitId, Answer = a.Value, AnswerEn = a.ValueEn },
                (s, a) => { s.Answer = a.Value; s.AnswerEn = a.ValueEn; }, ct);
            await UpsertAsync(db.Set<ProductsSurvey>(), visitId, request.ProductsAnswers,
                (s, a) => s.SurveyQuestionId == a.Id,
                a => new ProductsSurvey { SurveyQuestionId = a.Id, VisitId = visitId, Answer = a.Value, AnswerEn = a.ValueEn },
                (s, a) => { s.Answer = a.Value; s.AnswerEn = a.ValueEn; }, ct);

            // MOB-133: finish the visit (status 3, end time, end GPS) only if not already completed.
            if (details.StatusId != SurveyIds.VisitCompleted)
            {
                details.StatusId = SurveyIds.VisitCompleted;
                details.EndTime = clock.Now;
                details.EndLatitude = request.Latitude;
                details.EndLongitude = request.Longitude;
            }

            // MOB-134: the outlet master location follows the finish GPS of the visit.
            // Fix: a missing / zero fix no longer wipes the outlet location.
            if (request.Latitude is { } lat && request.Longitude is { } lng && (lat != 0 || lng != 0))
            {
                var outletId = await db.Set<Visit>().Where(v => v.VisitId == visitId).Select(v => v.OutletId).SingleAsync(ct);
                await db.Set<Outlet>().Where(o => o.OutletId == outletId)
                    .ExecuteUpdateAsync(s => s.SetProperty(o => o.CoordLat, lat).SetProperty(o => o.CoordLong, lng), ct);
            }

            db.Set<SurveySubmission>().Add(new SurveySubmission
            {
                SubmissionId = request.SubmissionId, VisitId = visitId, EmployeeId = employeeId,
                ReceivedAtUtc = clock.UtcNow, ResultStatus = "Success",
            });

            await db.SaveChangesAsync(ct);
            await tx.CommitAsync(ct);
        });

        log.LogInformation("Visit {VisitId} submitted by employee {EmployeeId}: {M} manufacturer, {C} cooler, {B} brand, {P} product answers",
            visitId, employeeId, request.ManufacturersAnswers.Count, request.CoolersAnswers.Count, request.BrandsAnswers.Count, request.ProductsAnswers.Count);
        return new SubmitVisitResponse("Success", AlreadyProcessed: false);
    }

    private async Task UpsertManufacturerAnswersAsync(long visitId, IReadOnlyList<SurveyAnswer> answers, CancellationToken ct) =>
        await UpsertAsync(db.Set<ManufacturersSurvey>(), visitId, answers,
            (s, a) => s.SurveyQuestionId == a.Id && !s.IsCoolerAnswer && s.CoolerEntityNo == null,
            a => new ManufacturersSurvey { SurveyQuestionId = a.Id, VisitId = visitId, Answer = a.Value, AnswerEn = a.ValueEn },
            (s, a) => { s.Answer = a.Value; s.AnswerEn = a.ValueEn; }, ct);

    /// <summary>MOB-127: cooler answers live in manufacturersSurveys with coolerEntityNo + isCoolerAnswer. Keyed per cooler (fix).</summary>
    private async Task UpsertCoolerAnswersAsync(long visitId, IReadOnlyList<CoolerAnswer> answers, CancellationToken ct)
    {
        if (answers.Count == 0) return;
        var existing = await db.Set<ManufacturersSurvey>().Where(s => s.VisitId == visitId && s.IsCoolerAnswer).ToListAsync(ct);
        foreach (var a in answers.GroupBy(a => (a.Id, a.CoolerNo)).Select(g => g.Last()))
        {
            var row = existing.FirstOrDefault(s => s.SurveyQuestionId == a.Id && s.CoolerEntityNo == a.CoolerNo);
            if (row is null)
                db.Set<ManufacturersSurvey>().Add(new ManufacturersSurvey
                {
                    SurveyQuestionId = a.Id, VisitId = visitId, CoolerEntityNo = a.CoolerNo, IsCoolerAnswer = true,
                    Answer = a.Value, AnswerEn = a.ValueEn,
                });
            else { row.Answer = a.Value; row.AnswerEn = a.ValueEn; }
        }
    }

    private static async Task UpsertAsync<TRow>(DbSet<TRow> set, long visitId, IReadOnlyList<SurveyAnswer> answers,
        Func<TRow, SurveyAnswer, bool> match, Func<SurveyAnswer, TRow> create, Action<TRow, SurveyAnswer> update, CancellationToken ct)
        where TRow : class
    {
        if (answers.Count == 0) return;
        var ids = answers.Select(a => a.Id).Distinct().ToList();
        var existing = await set.Where(s => EF.Property<long>(s, "VisitId") == visitId && ids.Contains(EF.Property<long>(s, "SurveyQuestionId"))).ToListAsync(ct);
        // Duplicate Ids in one payload (MOB-108/109 re-saves): the last answer wins, as in the legacy upsert.
        foreach (var a in answers.GroupBy(a => a.Id).Select(g => g.Last()))
        {
            var row = existing.FirstOrDefault(s => match(s, a));
            if (row is null) set.Add(create(a)); else update(row, a);
        }
    }

    /// <summary>
    /// Server-side copy of the device validation (MOB-092..MOB-106) plus integrity checks the legacy server lacked:
    /// every answered surveyQuestionId must belong to this visit's survey structure.
    /// </summary>
    private async Task ValidateAnswersAsync(long visitId, SubmitVisitRequest r, CancellationToken ct)
    {
        var errors = new Dictionary<string, string[]>();
        var structure = await GetSurveyStructureAsync(visitId, ct);

        var manufacturerQ = structure.Manufacturers.SelectMany(m => m.ManufacturersQuestions).ToDictionary(q => q.SurveyQuestionId);
        var coolerQ = structure.Manufacturers.SelectMany(m => m.CoolersQuestions).ToDictionary(q => q.SurveyQuestionId);
        var brandQ = structure.Industries.SelectMany(i => i.Segments).SelectMany(s => s.Brands).SelectMany(b => b.BrandsQuestions)
            .DistinctBy(q => q.SurveyQuestionId).ToDictionary(q => q.SurveyQuestionId);
        var products = structure.Industries.SelectMany(i => i.Segments).SelectMany(s => s.Brands).SelectMany(b => b.Products).ToList();
        var productQ = products.SelectMany(p => p.ProductsQuestions).DistinctBy(q => q.SurveyQuestionId).ToDictionary(q => q.SurveyQuestionId);

        void Unknown(string section, IEnumerable<long> ids, IReadOnlyDictionary<long, SurveyQuestion> allowed)
        {
            var bad = ids.Where(id => !allowed.ContainsKey(id)).Distinct().ToArray();
            if (bad.Length > 0) errors[section] = [$"Questions {string.Join(", ", bad)} are not part of this visit's survey."];
        }
        Unknown("manufacturersAnswers", r.ManufacturersAnswers.Select(a => a.Id), manufacturerQ);
        Unknown("coolersAnswers", r.CoolersAnswers.Select(a => a.Id), coolerQ);
        Unknown("brandsAnswers", r.BrandsAnswers.Select(a => a.Id), brandQ);
        Unknown("productsAnswers", r.ProductsAnswers.Select(a => a.Id), productQ);

        // MOB-129: answer columns are NVARCHAR(255) NOT NULL.
        var all = r.ManufacturersAnswers.Select(a => (a.Value, a.ValueEn)).Concat(r.BrandsAnswers.Select(a => (a.Value, a.ValueEn)))
            .Concat(r.ProductsAnswers.Select(a => (a.Value, a.ValueEn))).Concat(r.CoolersAnswers.Select(a => (a.Value, a.ValueEn)));
        if (all.Any(a => a.Value is null || a.ValueEn is null || a.Value.Length > 255 || a.ValueEn.Length > 255))
            errors["answers"] = ["Each answer must have a value of at most 255 characters."];

        // MOB-098: coolers are accepted only when question 68 was answered "Yes" for that manufacturer.
        if (r.CoolersAnswers.Count > 0)
        {
            var hasCoolersAnsweredYes = r.ManufacturersAnswers.Any(a =>
                manufacturerQ.TryGetValue(a.Id, out var q) && q.QuestionId == SurveyIds.QuestionHasCoolers && SurveyValidation.IsYes(a.Value, a.ValueEn));
            if (!hasCoolersAnsweredYes) errors["coolersAnswers"] = ["Cooler answers require the 'coolers' question to be answered Yes."];

            // MOB-100: per cooler, violating + empty shelves ≤ total shelves.
            foreach (var cooler in r.CoolersAnswers.GroupBy(a => a.CoolerNo))
            {
                double? Val(long questionId) => cooler.Where(a => coolerQ.TryGetValue(a.Id, out var q) && q.QuestionId == questionId)
                    .Select(a => SurveyValidation.Number(a.Value)).FirstOrDefault();
                if (!SurveyValidation.CoolerShelvesValid(Val(SurveyIds.QuestionCoolerTotalShelves),
                        Val(SurveyIds.QuestionCoolerViolatingShelves), Val(SurveyIds.QuestionCoolerEmptyShelves)))
                    errors[$"coolersAnswers[{cooler.Key}]"] = ["Violating and empty shelves cannot exceed the cooler's total shelves."];
            }
        }

        // MOB-102: per product, "not available on shelf" ⇒ faces must be 0.
        foreach (var p in products)
        {
            var byQuestion = p.ProductsQuestions.ToDictionary(q => q.QuestionId, q => q.SurveyQuestionId);
            SurveyAnswer? A(long questionId) => byQuestion.TryGetValue(questionId, out var sqid)
                ? r.ProductsAnswers.LastOrDefault(a => a.Id == sqid) : null;

            bool Consistent(long availabilityQ, long facesQ)
            {
                var avail = A(availabilityQ);
                return avail is null || SurveyValidation.AvailabilityConsistent(SurveyValidation.IsNo(avail.Value, avail.ValueEn), SurveyValidation.Number(A(facesQ)?.Value));
            }
            if (!Consistent(SurveyIds.QuestionWarmShelfAvailable, SurveyIds.QuestionWarmShelfFaces) ||
                !Consistent(SurveyIds.QuestionColdShelfAvailable, SurveyIds.QuestionColdShelfFaces))
                errors[$"productsAnswers[{p.ProductId}]"] = ["Shelf faces must be 0 when the product is not available on that shelf."];
        }

        // MOB-093: numeric answers (numeric / pricing / text-as-number) must be numbers ≥ 0.
        bool IsNumericType(SurveyQuestion q) => q.QuestionTypeId is SurveyIds.TypeNumeric or SurveyIds.TypePricing or SurveyIds.TypeText;
        void Numeric(string section, IEnumerable<SurveyAnswer> answers, IReadOnlyDictionary<long, SurveyQuestion> qs)
        {
            var bad = answers.Where(a => qs.TryGetValue(a.Id, out var q) && IsNumericType(q)
                                         && (SurveyValidation.Number(a.Value) is not { } n || n < 0)).Select(a => a.Id).ToArray();
            if (bad.Length > 0) errors[section + ".numeric"] = [$"Questions {string.Join(", ", bad)} need a number of 0 or more."];
        }
        Numeric("manufacturersAnswers", r.ManufacturersAnswers, manufacturerQ);
        Numeric("brandsAnswers", r.BrandsAnswers, brandQ);
        Numeric("productsAnswers", r.ProductsAnswers, productQ);
        Numeric("coolersAnswers", r.CoolersAnswers.Select(a => new SurveyAnswer(a.Id, a.Value, a.ValueEn)), coolerQ);

        if (errors.Count > 0) throw new RequestValidationException(errors);
    }

    // ------------------------------------------------------------------ helpers

    private async Task<long> RequireEmployeeAsync(CancellationToken ct) =>
        await me.GetEmployeeIdAsync(ct) ?? throw new ForbiddenException("This account is not registered as a surveyor.");

    /// <summary>MOB-140 fix: the visit must exist, be active and belong to the calling employee.</summary>
    private async Task<VisitDetail> LoadOwnedVisitDetailsAsync(long visitId, CancellationToken ct)
    {
        var employeeId = await RequireEmployeeAsync(ct);
        var visit = await db.Set<Visit>().Include(v => v.VisitDetail)
            .FirstOrDefaultAsync(v => v.VisitId == visitId && v.IsActive, ct)
            ?? throw new NotFoundException("Visit", visitId);
        if (visit.EmployeeId != employeeId) throw new ForbiddenException("This visit is not assigned to you.");
        return visit.VisitDetail ?? throw new BusinessRuleException("MOB-030", "This visit has no visit details.");
    }
}
