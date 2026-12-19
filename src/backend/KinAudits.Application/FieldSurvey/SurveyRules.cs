using System.Globalization;

namespace KinAudits.Application.FieldSurvey;

/// <summary>
/// Hard-coded identifiers the legacy system depends on (docs/business-rules/01 §2.5–2.10).
/// They are data in the live database, kept here as named constants so every use is searchable.
/// </summary>
public static class SurveyIds
{
    /// <summary>MOB-058: surveys.surveyId values.</summary>
    public const long ManufacturerSurvey = 1;
    public const long CoolerSurvey = 2;
    public const long BrandSurvey = 3;
    public const long ProductSurvey = 4;

    /// <summary>visitDetails/statuses: 1 = pending (DB default), 3 = completed (MOB-139).</summary>
    public const long VisitPending = 1;
    public const long VisitCompleted = 3;

    /// <summary>questionTypes.questionTypeId (MOB-076). Choices are loaded only for Mcq (MOB-060).</summary>
    public const long TypeMcq = 1, TypeYesNo = 2, TypeNumeric = 3, TypePricing = 4, TypeText = 5, TypeComments = 6;

    /// <summary>MOB-098: coolers are surveyed only when this manufacturer question is answered "Yes".</summary>
    public const long QuestionHasCoolers = 68;

    /// <summary>MOB-100: cooler shelves.</summary>
    public const long QuestionCoolerTotalShelves = 52, QuestionCoolerViolatingShelves = 55, QuestionCoolerEmptyShelves = 57;

    /// <summary>MOB-102/103: product shelf availability → faces.</summary>
    public const long QuestionWarmShelfAvailable = 41, QuestionWarmShelfFaces = 42;
    public const long QuestionColdShelfAvailable = 44, QuestionColdShelfFaces = 46;

    public const string YesAr = "نعم", NoAr = "لا", YesEn = "Yes", NoEn = "No";
}

public static class SurveyValidation
{
    public static bool IsNo(string? value, string? valueEn) =>
        value?.Trim() == SurveyIds.NoAr || string.Equals(valueEn?.Trim(), SurveyIds.NoEn, StringComparison.OrdinalIgnoreCase);

    public static bool IsYes(string? value, string? valueEn) =>
        value?.Trim() == SurveyIds.YesAr || string.Equals(valueEn?.Trim(), SurveyIds.YesEn, StringComparison.OrdinalIgnoreCase);

    public static double? Number(string? value) =>
        double.TryParse(value, NumberStyles.Float, CultureInfo.InvariantCulture, out var d) ? d : null;

    /// <summary>MOB-100: violating + empty shelves must not exceed total shelves (T − V ≥ 0 and T − V ≥ E).</summary>
    public static bool CoolerShelvesValid(double? total, double? violating, double? empty)
    {
        if (total is null) return true; // nothing to compare against
        var v = violating ?? 0;
        var e = empty ?? 0;
        return total.Value - v >= 0 && total.Value - v >= e;
    }

    /// <summary>MOB-102: if availability = "No" the matching faces count must not be &gt; 0.</summary>
    public static bool AvailabilityConsistent(bool availableIsNo, double? faces) => !availableIsNo || (faces ?? 0) <= 0;
}
