using System.Text.RegularExpressions;
using Microsoft.Extensions.Options;

namespace KinAudits.Infrastructure.Reporting;

/// <summary>The RDL files the API may run. A report is addressed by its file name without ".rdl" (the legacy reportTemplateKey).</summary>
public interface IReportCatalog
{
    IReadOnlyList<string> Names { get; }

    /// <summary>Full path of the report, or null when there is no such report. Never resolves outside the reports folder.</summary>
    string? Find(string reportName);

    /// <summary>The subreports a report embeds (&lt;Subreport&gt;&lt;ReportName&gt;), resolved to paths.</summary>
    IReadOnlyList<(string Name, string Path)> SubreportsOf(string reportPath);
}

public sealed partial class ReportCatalog : IReportCatalog
{
    private readonly string _folder;
    private readonly Dictionary<string, string> _reports;

    public ReportCatalog(IOptions<BoldReportsOptions> options)
    {
        _folder = Path.GetFullPath(string.IsNullOrWhiteSpace(options.Value.ReportsPath)
            ? Path.Combine(AppContext.BaseDirectory, "Reporting", "Reports")
            : options.Value.ReportsPath);
        _reports = Directory.Exists(_folder)
            ? Directory.EnumerateFiles(_folder, "*.rdl", SearchOption.TopDirectoryOnly)
                .ToDictionary(f => Path.GetFileNameWithoutExtension(f), f => f, StringComparer.OrdinalIgnoreCase)
            : new(StringComparer.OrdinalIgnoreCase);
        Names = _reports.Keys.Order(StringComparer.OrdinalIgnoreCase).ToList();
    }

    public string Folder => _folder;

    public IReadOnlyList<string> Names { get; }

    public string? Find(string reportName)
    {
        if (string.IsNullOrWhiteSpace(reportName)) return null;
        // The legacy code built paths like "/RetailAuditReports/<key>"; accept that form and a trailing ".rdl".
        var name = reportName.Trim().Replace('\\', '/');
        name = name[(name.LastIndexOf('/') + 1)..];
        if (name.EndsWith(".rdl", StringComparison.OrdinalIgnoreCase)) name = name[..^4];
        return _reports.GetValueOrDefault(name);
    }

    public IReadOnlyList<(string Name, string Path)> SubreportsOf(string reportPath)
    {
        var found = new List<(string, string)>();
        var seen = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        void Walk(string path)
        {
            foreach (Match m in SubreportName().Matches(File.ReadAllText(path)))
            {
                var name = m.Groups[1].Value.Trim();
                if (!seen.Add(name)) continue;
                var sub = Find(name) ?? throw new InvalidOperationException(
                    $"{Path.GetFileName(path)} embeds the subreport '{name}', which is not in {_folder}.");
                found.Add((name, sub));
                Walk(sub); // VisitLog_Manufacturers embeds VisitLog_Coolers
            }
        }
        Walk(reportPath);
        return found;
    }

    [GeneratedRegex(@"<Subreport\b[^>]*>.*?<ReportName>([^<]+)</ReportName>", RegexOptions.Singleline)]
    private static partial Regex SubreportName();
}
