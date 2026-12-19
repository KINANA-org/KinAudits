namespace KinAudits.Application.Planning;

/// <summary>One data row of the import sheet (legacy Excel/outletimport.aspx columns, MD-174, plus an optional Region).</summary>
public record OutletImportRow(
    int RowNumber, string? Chain, string? Name, string? NameEn, string? Address, string? Type, string? Tel, string? Fax,
    string? Contact, string? ContactTel, string? ContactEmail, string? District, string? Region, string? Grade, string? Remarks);

public record OutletImportIssue(int RowNumber, string? Name, string? District, IReadOnlyList<string> Problems);

/// <summary>
/// Result of a check (<c>Imported = 0</c>) or of an import. <c>IssuesFile</c> is an .xlsx with the rejected rows and
/// their problems, ready to fix and upload again (legacy Outlets_Issues_*.xlsx, MD-175).
/// </summary>
public record OutletImportResult(int TotalRows, int ValidRows, int Imported, IReadOnlyList<OutletImportIssue> Issues, string? IssuesFileBase64);

public interface IOutletImportService
{
    /// <summary>Reads the first sheet. With <paramref name="commit"/> = false nothing is saved (check only).</summary>
    Task<OutletImportResult> ImportAsync(Stream xlsx, bool commit, CancellationToken ct);

    /// <summary>An empty workbook with the expected header row.</summary>
    byte[] Template();
}
