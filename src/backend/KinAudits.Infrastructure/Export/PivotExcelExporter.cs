using ClosedXML.Excel;
using KinAudits.Application.ClientPortal;

namespace KinAudits.Infrastructure.Export;

public interface IPivotExcelExporter
{
    /// <summary>The pivot as an .xlsx, with the filter summary above it (RPT-038). Missing cells show NA.</summary>
    byte[] Export(PivotResult pivot, IReadOnlyList<string> title, bool arabic);
}

public sealed class PivotExcelExporter : IPivotExcelExporter
{
    public byte[] Export(PivotResult pivot, IReadOnlyList<string> title, bool arabic)
    {
        using var wb = new XLWorkbook();
        var ws = wb.AddWorksheet(arabic ? "لوحة المؤشرات" : "Dashboard");
        ws.RightToLeft = arabic;

        var line = 1;
        foreach (var t in title.Where(t => !string.IsNullOrWhiteSpace(t)))
        {
            ws.Cell(line, 1).Value = t;
            ws.Cell(line, 1).Style.Font.Bold = line == 1;
            line++;
        }
        line++;

        var hasOutlets = pivot.Rows.Any(r => r.OutletCount != null);
        var header = line;
        var col = 1;
        ws.Cell(header, col++).Value = arabic ? "المنطقة" : "Locations";
        if (hasOutlets) ws.Cell(header, col++).Value = arabic ? "عدد المنافذ" : "Number of Outlets";
        foreach (var c in pivot.Columns)
        {
            var cell = ws.Cell(header, col++);
            cell.Value = string.Join("\n", arabic ? c.LinesAr : c.Lines);
            cell.Style.Alignment.WrapText = true;
        }
        var headerRange = ws.Range(header, 1, header, col - 1);
        headerRange.Style.Font.Bold = true;
        headerRange.Style.Fill.BackgroundColor = XLColor.FromHtml("#DCE6F2");
        headerRange.Style.Alignment.Vertical = XLAlignmentVerticalValues.Center;

        var percent = pivot.ValueKind == "percent";
        foreach (var r in pivot.Rows)
        {
            line++;
            col = 1;
            ws.Cell(line, col++).Value = arabic ? r.LocationName : r.LocationNameEn;
            if (hasOutlets) ws.Cell(line, col++).Value = r.OutletCount ?? 0;
            foreach (var c in pivot.Columns)
            {
                var cell = ws.Cell(line, col++);
                if (r.Values.TryGetValue(c.Id, out var v) && v is { } value)
                {
                    cell.Value = percent ? value / 100 : value;
                    cell.Style.NumberFormat.Format = percent ? "0%" : "#,##0.##";
                }
                else cell.Value = "NA";
                cell.Style.Alignment.Horizontal = XLAlignmentHorizontalValues.Center;
            }
        }

        ws.Column(1).Width = 24;
        for (var i = 2; i < col; i++) ws.Column(i).Width = 16;
        ws.SheetView.FreezeRows(header);
        using var ms = new MemoryStream();
        wb.SaveAs(ms);
        return ms.ToArray();
    }
}
