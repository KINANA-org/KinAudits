using ClosedXML.Excel;
using KinAudits.Application.Reports;

namespace KinAudits.Infrastructure.Export;

public interface IVisitLogExcelExporter
{
    /// <summary>The visits log as an .xlsx: a Visits sheet (one row per visit) and an Answers sheet (one row per answer).</summary>
    byte[] Export(VisitLog log, IReadOnlyList<string> title, bool arabic);
}

/// <summary>Replaces the legacy VisitLog.rdl with its nested sub-reports (RPT-118) by two flat, filterable sheets.</summary>
public sealed class VisitLogExcelExporter : IVisitLogExcelExporter
{
    public byte[] Export(VisitLog log, IReadOnlyList<string> title, bool arabic)
    {
        using var wb = new XLWorkbook();

        var visits = wb.AddWorksheet(arabic ? "الزيارات" : "Visits");
        visits.RightToLeft = arabic;
        var line = Title(visits, title, arabic
            ? $"عدد الزيارات: {log.Visits.Count}" + (log.Truncated ? $" (من {log.Total})" : "")
            : $"Number of visits: {log.Visits.Count}" + (log.Truncated ? $" (of {log.Total})" : ""));
        string[] visitHeads = arabic
            ? ["رقم الزيارة", "المنفذ", "نوع المنفذ", "السلسلة", "المدينة", "المنطقة", "الحي", "العنوان", "الباحث", "الشهر", "البداية", "النهاية", "الحملات"]
            : ["Visit", "Outlet", "Outlet type", "Chain", "City", "Region", "District", "Address", "Surveyor", "Month", "Started", "Ended", "Campaigns"];
        var header = line;
        Header(visits, header, visitHeads);
        foreach (var v in log.Visits)
        {
            line++;
            var r = v.Visit;
            object?[] values =
            [
                r.VisitId, arabic ? r.OutletName : En(r.OutletNameEn, r.OutletName), r.OutletTypeName, r.ChainName, r.CityName, r.RegionName,
                r.DistrictName, v.OutletAddress, r.EmployeeName, $"{r.Month:00}/{r.Year}", r.StartTime, r.EndTime, v.Campaigns,
            ];
            Row(visits, line, values);
        }
        Finish(visits, header, visitHeads.Length);

        var answers = wb.AddWorksheet(arabic ? "الإجابات" : "Answers");
        answers.RightToLeft = arabic;
        line = Title(answers, title, null);
        string[] answerHeads = arabic
            ? ["رقم الزيارة", "المنفذ", "النهاية", "النوع", "العنصر", "رقم الثلاجة", "السؤال", "الإجابة"]
            : ["Visit", "Outlet", "Ended", "Group", "Item", "Cooler", "Question", "Answer"];
        header = line;
        Header(answers, header, answerHeads);
        foreach (var v in log.Visits)
            foreach (var a in v.Answers)
            {
                line++;
                object?[] values =
                [
                    v.Visit.VisitId, arabic ? v.Visit.OutletName : En(v.Visit.OutletNameEn, v.Visit.OutletName), v.Visit.EndTime, Group(a.Group, arabic),
                    arabic ? a.Entity : En(a.EntityEn, a.Entity), a.CoolerNo,
                    arabic ? a.Question : En(a.QuestionEn, a.Question),
                    // Answers are shown as ISNULL(NULLIF(answerEN,''),answer) in English (RPT-118).
                    arabic ? a.Answer : En(a.AnswerEn, a.Answer),
                ];
                Row(answers, line, values);
            }
        Finish(answers, header, answerHeads.Length);

        using var ms = new MemoryStream();
        wb.SaveAs(ms);
        return ms.ToArray();
    }

    private static int Title(IXLWorksheet ws, IReadOnlyList<string> title, string? extra)
    {
        var line = 1;
        foreach (var t in title.Where(t => !string.IsNullOrWhiteSpace(t)).Append(extra).OfType<string>())
        {
            ws.Cell(line, 1).Value = t;
            ws.Cell(line, 1).Style.Font.Bold = line == 1;
            line++;
        }
        return line + 1;
    }

    private static void Header(IXLWorksheet ws, int line, string[] heads)
    {
        for (var i = 0; i < heads.Length; i++) ws.Cell(line, i + 1).Value = heads[i];
        var range = ws.Range(line, 1, line, heads.Length);
        range.Style.Font.Bold = true;
        range.Style.Fill.BackgroundColor = XLColor.FromHtml("#DCE6F2");
    }

    private static void Row(IXLWorksheet ws, int line, object?[] values)
    {
        for (var i = 0; i < values.Length; i++)
        {
            var cell = ws.Cell(line, i + 1);
            switch (values[i])
            {
                case null: break;
                case DateTime d: cell.Value = d; cell.Style.NumberFormat.Format = "dd/mm/yyyy hh:mm"; break;
                case long n: cell.Value = n; break;
                default: cell.Value = values[i]!.ToString(); break;
            }
        }
    }

    private static void Finish(IXLWorksheet ws, int header, int columns)
    {
        if (ws.LastRowUsed()?.RowNumber() > header) ws.Range(header, 1, ws.LastRowUsed()!.RowNumber(), columns).SetAutoFilter();
        ws.Columns(1, columns).AdjustToContents(header, header + 200, 8, 50);
        ws.SheetView.FreezeRows(header);
    }

    /// <summary>English text, or the Arabic one when the English is missing or blank.</summary>
    private static string En(string? en, string ar) => string.IsNullOrWhiteSpace(en) ? ar : en;

    private static string Group(string group, bool arabic) => (group, arabic) switch
    {
        ("manufacturers", true) => "المصنعين", ("manufacturers", false) => "Manufacturers",
        ("coolers", true) => "الثلاجات", ("coolers", false) => "Coolers",
        ("brands", true) => "العلامات التجارية", ("brands", false) => "Brands",
        ("products", true) => "المنتجات", ("products", false) => "Products",
        _ => group,
    };
}
