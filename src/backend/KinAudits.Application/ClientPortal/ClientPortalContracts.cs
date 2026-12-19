namespace KinAudits.Application.ClientPortal;

/// <summary>Who is looking at the portal (RPT-004/005/008).</summary>
public record PortalContext(bool IsAdmin, long? CustomerId, string? CustomerName, string? CustomerNameEn, string UserName);

// ---------- dashboard ----------

/// <summary>
/// Location grouping of the dashboard pivots (RPT-022/023). Replaces the legacy sentinels:
/// All = -111 (one aggregated row), Cities = -99 (one row per city), City = one row per region of <c>CityId</c>.
/// </summary>
public enum LocationMode { All, Cities, City }

public enum CalculationMethod { Percentage = 1, Number = 2 }

public static class DashboardReports
{
    public const long Availability = 89;
    public const long Coolers = -200;          // synthetic id (RPT-026)
    public const long CoolerQuestionId = 53;   // RPT-034
    public const long DoorsChoiceListId = 3;   // RPT-025

    /// <summary>Report-type dropdown in legacy order (RPT-026).</summary>
    public static readonly long[] All = [Availability, Coolers, 23, 26, 33, 35, 36, 39];
}

public record PivotRequest(
    long ReportId,
    LocationMode Location = LocationMode.Cities,
    long? CityId = null,
    long? CategoryId = null,
    long? PackUseId = null,
    string? Doors = null,
    CalculationMethod Calculation = CalculationMethod.Percentage,
    DateOnly? From = null,
    DateOnly? To = null,
    long? ExecutionId = null);

/// <summary>One pivot column: a product (availability) or a manufacturer. Lines are shown stacked (RPT-030).</summary>
public record PivotColumn(long Id, IReadOnlyList<string> Lines, IReadOnlyList<string> LinesAr);

/// <summary>A location row. <c>Values</c> holds a number per column id; a missing key or null is shown as NA.</summary>
public record PivotRow(long LocationId, string LocationName, string LocationNameEn, int? OutletCount, IReadOnlyDictionary<long, decimal?> Values);

/// <summary>Template: availability | coolers | topshop. ValueKind: percent | count | sum.</summary>
public record PivotResult(string Template, string ValueKind, string? QuestionText, IReadOnlyList<PivotColumn> Columns, IReadOnlyList<PivotRow> Rows);

public record NamedOption(long Id, string Name, string? NameEn);
public record DoorOption(string Value, int Doors);

public record DashboardOptions(
    IReadOnlyList<long> ReportIds, IReadOnlyList<NamedOption> Cities, IReadOnlyList<NamedOption> Categories,
    IReadOnlyList<DoorOption> Doors, DateOnly DefaultFrom, DateOnly DefaultTo);

// ---------- ready-made ----------

/// <summary>A completed execution as a card (RPT-041..047). Mode: 1 Period, 2 Months, 3 Date.</summary>
public record ExecutionCard(
    long ExecutionId, long DealId, string CampaignName, string CampaignNameEn, string Title, string TitleEn,
    long Mode, DateTime Start, DateTime End, DateTime? GeneratedAt,
    int Cities, int Regions, int Districts, int Outlets, int Reports);

public record ExecutionOverview(ExecutionCard Execution, DashboardOptions Options);

public interface IClientPortalService
{
    Task<PortalContext> ContextAsync(CancellationToken ct);
    Task<DashboardOptions> DashboardOptionsAsync(CancellationToken ct);
    Task<PivotResult> PivotAsync(PivotRequest request, CancellationToken ct);
    Task<IReadOnlyList<NamedOption>> DealsAsync(CancellationToken ct);
    Task<IReadOnlyList<ExecutionCard>> ExecutionsAsync(long? dealId, CancellationToken ct);
    Task<ExecutionOverview> ExecutionAsync(long executionId, CancellationToken ct);
}
