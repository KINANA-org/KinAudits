using System.Text.RegularExpressions;
using ClosedXML.Excel;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.Planning;
using KinAudits.Domain.Entities;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Infrastructure.Import;

/// <summary>
/// Excel outlet import (MD-174/175). Chain, type and district are matched by exact Arabic name, as before.
/// Changes: a district name used in several regions needs the Region column (the legacy lookup took any match);
/// duplicates inside the file are caught; all valid rows are saved in one transaction; the upload is never written to disk (D-11).
/// </summary>
public sealed partial class OutletImportService(KinAuditsDbContext db, ICurrentUser current, IClock clock) : IOutletImportService
{
    public const int MaxRows = 5000;

    /// <summary>Header names as in the legacy sheet, plus Region (optional).</summary>
    public static readonly string[] Columns =
        ["Chain", "Name", "NameEN", "Address", "Type", "Tel", "Fax", "Contact", "ContactTel", "ContactEmail", "District", "Region", "Grade", "Remarks"];

    [GeneratedRegex(@"^[A-Da-d]$")] private static partial Regex GradeRx();
    [GeneratedRegex(@"^[^@\s]+@[^@\s]+\.[^@\s]+$")] private static partial Regex EmailRx();

    public byte[] Template()
    {
        using var wb = new XLWorkbook();
        var ws = wb.AddWorksheet("Outlets");
        for (var i = 0; i < Columns.Length; i++) ws.Cell(1, i + 1).Value = Columns[i];
        StyleHeader(ws, Columns.Length);
        ws.Cell(2, 2).Value = "مثال: سوبر ماركت النور";
        ws.Cell(2, 5).Value = "بقالة كبيرة";
        ws.Cell(2, 11).Value = "اسم الحي كما في النظام";
        ws.Cell(2, 13).Value = "A";
        ws.Row(2).Style.Font.Italic = true;
        ws.Row(2).Style.Font.FontColor = XLColor.Gray;
        ws.Columns().AdjustToContents();
        return Save(wb);
    }

    public async Task<OutletImportResult> ImportAsync(Stream xlsx, bool commit, CancellationToken ct)
    {
        var rows = Read(xlsx);

        var chains = await db.Chains.AsNoTracking().Select(c => new { c.ChainId, c.ChainName }).ToListAsync(ct);
        var types = await db.OutletTypes.AsNoTracking().Select(t => new { t.OutletTypeId, t.OutletTypeName }).ToListAsync(ct);
        var districts = await db.Districts.AsNoTracking()
            .Select(d => new { d.DistrictId, d.DistrictName, d.Region.RegionName }).ToListAsync(ct);
        var districtIds = districts.Select(d => d.DistrictId).ToList();
        // MD-174: a row is rejected when (outletName, districtId) already exists.
        var existing = (await db.Outlets.AsNoTracking().Select(o => new { o.OutletName, o.DistrictId }).ToListAsync(ct))
            .Select(o => Key(o.OutletName, o.DistrictId)).ToHashSet();

        var issues = new List<OutletImportIssue>();
        var valid = new List<Outlet>();
        var seen = new HashSet<string>();
        var now = clock.Now; // D-31: a real timestamp (legacy wrote a 12-hour string without AM/PM)

        foreach (var r in rows)
        {
            var problems = new List<string>();
            var name = r.Name?.Trim();
            if (string.IsNullOrEmpty(name)) problems.Add("Name is required.");
            else if (name.Length > 255) problems.Add("Name is longer than 255 characters.");

            var nameEn = Clean(r.NameEn);
            if (nameEn is not null && (!TextSearch.FitsVarchar(nameEn) || nameEn.Length > 255)) problems.Add("NameEN must be English text of at most 255 characters.");

            long? chainId = null;
            if (Clean(r.Chain) is { } chainName)
            {
                var match = chains.Where(c => c.ChainName.Trim() == chainName).ToList();
                if (match.Count == 0) problems.Add($"Chain '{chainName}' was not found.");
                else chainId = match[0].ChainId;
            }

            long? typeId = null;
            if (Clean(r.Type) is not { } typeName) problems.Add("Type is required.");
            else
            {
                var match = types.Where(t => t.OutletTypeName.Trim() == typeName).ToList();
                if (match.Count == 0) problems.Add($"Type '{typeName}' was not found.");
                else typeId = match[0].OutletTypeId;
            }

            long? districtId = null;
            if (Clean(r.District) is not { } districtName) problems.Add("District is required.");
            else
            {
                var match = districts.Where(d => d.DistrictName.Trim() == districtName).ToList();
                if (Clean(r.Region) is { } regionName) match = match.Where(d => d.RegionName.Trim() == regionName).ToList();
                if (match.Count == 0) problems.Add(Clean(r.Region) is null ? $"District '{districtName}' was not found." : $"District '{districtName}' was not found in region '{r.Region!.Trim()}'.");
                else if (match.Count > 1) problems.Add($"District '{districtName}' exists in several regions ({string.Join(", ", match.Select(m => m.RegionName))}); fill in the Region column.");
                else districtId = match[0].DistrictId;
            }

            var grade = Clean(r.Grade)?.ToUpperInvariant() ?? "A"; // MD-163: A–D, default A
            if (!GradeRx().IsMatch(grade)) problems.Add("Grade must be A, B, C or D.");
            var email = Clean(r.ContactEmail);
            if (email is not null && !EmailRx().IsMatch(email)) problems.Add("ContactEmail is not a valid e-mail.");
            foreach (var (label, value) in new[] { ("Address", r.Address), ("Tel", r.Tel), ("Fax", r.Fax), ("Contact", r.Contact), ("ContactTel", r.ContactTel), ("ContactEmail", r.ContactEmail), ("Remarks", r.Remarks) })
                if (Clean(value) is { Length: > 255 }) problems.Add($"{label} is longer than 255 characters.");

            if (name is not null && districtId is { } dId)
            {
                var key = Key(name, dId);
                if (existing.Contains(key)) problems.Add("An outlet with this name already exists in this district.");
                else if (!seen.Add(key)) problems.Add("This outlet appears more than once in the file.");
            }

            if (problems.Count > 0)
            {
                issues.Add(new OutletImportIssue(r.RowNumber, name, Clean(r.District), problems));
                continue;
            }

            // MD-175: creator = current user, active, creation date now, no coordinates or segments.
            valid.Add(new Outlet
            {
                OutletName = name!,
                OutletNameEn = nameEn,
                OutletAddress = Clean(r.Address),
                ChainId = chainId,
                OutletTypeId = typeId,
                DistrictId = districtId!.Value,
                OutletTelNo = Clean(r.Tel),
                OutletFax = Clean(r.Fax),
                ContactPerson = Clean(r.Contact),
                ContactTelNo = Clean(r.ContactTel),
                ContactEmail = email,
                Grade = grade,
                Remarks = Clean(r.Remarks),
                CreatorUserId = current.UserId,
                IsActive = true,
                CreationDate = now,
            });
        }

        var imported = 0;
        if (commit && valid.Count > 0)
        {
            var strategy = db.Database.CreateExecutionStrategy();
            await strategy.ExecuteAsync(async () =>
            {
                await using var tx = await db.Database.BeginTransactionAsync(ct);
                db.Outlets.AddRange(valid);
                await db.SaveChangesAsync(ct);
                await tx.CommitAsync(ct);
            });
            imported = valid.Count;
        }

        var issuesFile = issues.Count > 0 ? Convert.ToBase64String(IssuesWorkbook(rows, issues)) : null;
        return new OutletImportResult(rows.Count, valid.Count, imported, issues, issuesFile);
    }

    private static List<OutletImportRow> Read(Stream xlsx)
    {
        XLWorkbook wb;
        try { wb = new XLWorkbook(xlsx); }
        catch (Exception)
        {
            throw new RequestValidationException(new Dictionary<string, string[]> { ["file"] = ["The file is not a valid Excel workbook (.xlsx)."] });
        }

        using (wb)
        {
            var ws = wb.Worksheets.First();
            var header = ws.Row(1);
            var map = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            foreach (var cell in header.CellsUsed())
                map.TryAdd(cell.GetString().Trim().Replace(" ", ""), cell.Address.ColumnNumber);

            var missing = new[] { "Name", "Type", "District" }.Where(c => !map.ContainsKey(c)).ToList();
            if (missing.Count > 0)
                throw new RequestValidationException(new Dictionary<string, string[]>
                {
                    ["file"] = [$"Missing column(s): {string.Join(", ", missing)}. Download the template for the expected header row."]
                });

            string? Get(IXLRow row, string column) => map.TryGetValue(column, out var c) ? row.Cell(c).GetFormattedString() : null;

            var rows = new List<OutletImportRow>();
            var last = ws.LastRowUsed()?.RowNumber() ?? 1;
            for (var i = 2; i <= last; i++)
            {
                var row = ws.Row(i);
                if (row.IsEmpty()) continue;
                rows.Add(new OutletImportRow(i, Get(row, "Chain"), Get(row, "Name"), Get(row, "NameEN"), Get(row, "Address"), Get(row, "Type"),
                    Get(row, "Tel"), Get(row, "Fax"), Get(row, "Contact"), Get(row, "ContactTel"), Get(row, "ContactEmail"),
                    Get(row, "District"), Get(row, "Region"), Get(row, "Grade"), Get(row, "Remarks")));
                if (rows.Count > MaxRows)
                    throw new RequestValidationException(new Dictionary<string, string[]> { ["file"] = [$"At most {MaxRows} rows per file."] });
            }
            if (rows.Count == 0)
                throw new RequestValidationException(new Dictionary<string, string[]> { ["file"] = ["The sheet has no data rows."] });
            return rows;
        }
    }

    private static byte[] IssuesWorkbook(List<OutletImportRow> rows, List<OutletImportIssue> issues)
    {
        using var wb = new XLWorkbook();
        var ws = wb.AddWorksheet("Issues");
        var headers = Columns.Append("Row").Append("Issues").ToArray();
        for (var i = 0; i < headers.Length; i++) ws.Cell(1, i + 1).Value = headers[i];
        StyleHeader(ws, headers.Length);

        var byRow = rows.ToDictionary(r => r.RowNumber);
        var line = 2;
        foreach (var issue in issues)
        {
            var r = byRow[issue.RowNumber];
            string?[] values = [r.Chain, r.Name, r.NameEn, r.Address, r.Type, r.Tel, r.Fax, r.Contact, r.ContactTel, r.ContactEmail, r.District, r.Region, r.Grade, r.Remarks];
            for (var i = 0; i < values.Length; i++) ws.Cell(line, i + 1).Value = values[i] ?? "";
            ws.Cell(line, values.Length + 1).Value = r.RowNumber;
            ws.Cell(line, values.Length + 2).Value = string.Join(" ", issue.Problems);
            ws.Cell(line, values.Length + 2).Style.Font.FontColor = XLColor.DarkRed;
            line++;
        }
        ws.Columns().AdjustToContents(1, line, 8, 60);
        return Save(wb);
    }

    private static void StyleHeader(IXLWorksheet ws, int count)
    {
        var range = ws.Range(1, 1, 1, count);
        range.Style.Font.Bold = true;
        range.Style.Fill.BackgroundColor = XLColor.FromHtml("#DCE6F2");
        ws.SheetView.FreezeRows(1);
    }

    private static byte[] Save(XLWorkbook wb)
    {
        using var ms = new MemoryStream();
        wb.SaveAs(ms);
        return ms.ToArray();
    }

    private static string Key(string name, long districtId) => $"{districtId}|{name.Trim()}";
    private static string? Clean(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}
