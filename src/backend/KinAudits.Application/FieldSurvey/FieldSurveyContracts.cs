namespace KinAudits.Application.FieldSurvey;

// Contracts for the mobile surveyor app. Shapes follow the legacy MobileService JSON
// (docs/business-rules/01-mobile-field-survey.md §3) so field names stay recognisable,
// but use plain REST + JSON instead of ASMX form posts.

public record VisitPlanResponse(VisitCounters Counters, IReadOnlyList<PlanCity> Cities);

/// <summary>MOB-035: total = all statuses, remaining = status ≠ 3, current schedule month/year.</summary>
public record VisitCounters(int TotalVisitsCount, int RemainingVisitsCount);

public record PlanCity(long CityId, string CityName, string? CityNameEn, IReadOnlyList<PlanRegion> Regions);
public record PlanRegion(long RegionId, string RegionName, string? RegionNameEn, IReadOnlyList<PlanDistrict> Districts);
public record PlanDistrict(long DistrictId, string DistrictName, string? DistrictNameEn, IReadOnlyList<PlanOutlet> Outlets);

public record PlanOutlet(
    long OutletId, string OutletName, string? OutletAddress, string? OutletImagePath,
    long ChainId, string ChainName, long? OutletTypeId, string? OutletTypeName,
    double? Latitude, double? Longitude,
    IReadOnlyList<PlanVisit> Visits);

/// <summary>MOB-034: assigned date/time strings are produced by the client in its own locale; raw value supplied.</summary>
public record PlanVisit(long VisitId, long OutletId, long VisitFreqNo, DateTime AssignedDate, DateTime? DeadlineDate);

public record StartVisitRequest(double? Latitude, double? Longitude);

// ---------- survey structure ----------

public record SurveyStructureResponse(long VisitId, IReadOnlyList<SurveyManufacturer> Manufacturers, IReadOnlyList<SurveyIndustry> Industries, SurveyLimits Limits);

public record SurveyLimits(int MaxCoolerQuestions, int MaxProductQuestions, int MaxBrandQuestions);

public record SurveyQuestion(
    long SurveyQuestionId, long QuestionId, long DependQuestionId, string QuestionShortText, string? QuestionTextEn,
    long QuestionTypeId, IReadOnlyList<SurveyChoice> Choices);

public record SurveyChoice(long ChoiceId, string ChoiceText, string ChoiceTextEn);

public record SurveyManufacturer(
    long ManufacturerId, string ManufacturerName, string? ManufacturerNameEn, string? LogoPath, bool IsProvideCoolers,
    IReadOnlyList<SurveyQuestion> ManufacturersQuestions, IReadOnlyList<SurveyQuestion> CoolersQuestions);

public record SurveyIndustry(long IndustryId, string IndustryName, string? IndustryNameEn, IReadOnlyList<SurveySegment> Segments);
public record SurveySegment(long SegmentId, string SegmentName, string? SegmentNameEn, IReadOnlyList<SurveyBrand> Brands);
public record SurveyBrand(long BrandId, string BrandName, string? BrandNameEn, IReadOnlyList<SurveyQuestion> BrandsQuestions, IReadOnlyList<SurveyProduct> Products);
public record SurveyProduct(long ProductId, string? ProductName, long CategoryId, string CategoryName, string SizeDisplayText, IReadOnlyList<SurveyQuestion> ProductsQuestions);

// ---------- submission ----------

/// <summary>
/// Final answers of a visit. <see cref="SubmissionId"/> is generated once on the device and reused on
/// every retry so a resend never applies twice (replaces the legacy re-upsert + remarks counter).
/// </summary>
public record SubmitVisitRequest(
    Guid SubmissionId,
    double? Latitude,
    double? Longitude,
    IReadOnlyList<SurveyAnswer> ManufacturersAnswers,
    IReadOnlyList<CoolerAnswer> CoolersAnswers,
    IReadOnlyList<SurveyAnswer> BrandsAnswers,
    IReadOnlyList<SurveyAnswer> ProductsAnswers);

/// <summary>MOB-112: Id = surveyQuestionId; value = Arabic/raw, valueEn = English/raw.</summary>
public record SurveyAnswer(long Id, string Value, string ValueEn);

public record CoolerAnswer(long Id, int CoolerNo, string Value, string ValueEn);

public record SubmitVisitResponse(string Status, bool AlreadyProcessed);

public interface IFieldSurveyService
{
    Task<VisitPlanResponse> GetVisitPlanAsync(CancellationToken ct);
    Task StartVisitAsync(long visitId, StartVisitRequest request, CancellationToken ct);
    Task<SurveyStructureResponse> GetSurveyStructureAsync(long visitId, CancellationToken ct);
    Task<SubmitVisitResponse> SubmitVisitAsync(long visitId, SubmitVisitRequest request, CancellationToken ct);
}
