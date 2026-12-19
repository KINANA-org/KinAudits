using BoldReports.Web;
using BoldReports.Writer;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace KinAudits.Infrastructure.Reporting;

public enum ReportFormat { Pdf, Excel, Word, Html, PowerPoint, Csv }

public sealed record RenderedReport(byte[] Content, string ContentType, string FileName);

/// <summary>Renders one of the RDL reports to a file on the server (downloads, and the execution run's report files).</summary>
public interface IReportRenderer
{
    /// <param name="reportName">File name without ".rdl" (the legacy reportTemplateKey).</param>
    /// <param name="parameters">RDL parameters; repeat a name for a multi-value parameter, a null value sends NULL.</param>
    Task<RenderedReport> RenderAsync(string reportName, ReportFormat format,
        IReadOnlyCollection<KeyValuePair<string, string?>> parameters, CancellationToken ct);
}

/// <summary>
/// Points the reports at the API's database. The converted RDL files carry a placeholder connection string
/// (tools/convert-rdl-to-bold.py); <see cref="Open"/> swaps in the real one as a report or subreport is loaded,
/// so every data source, subreports included, connects without per-name credentials.
/// </summary>
public sealed class ReportDataSources(IConfiguration config, IOptions<BoldReportsOptions> options)
{
    /// <summary>The ConnectString the conversion script writes; keep in step with tools/convert-rdl-to-bold.py.</summary>
    public const string Placeholder = "Data Source=.;Initial Catalog=RetailAudit";

    public string ConnectionString { get; } = config.GetConnectionString(options.Value.ConnectionStringName)
        ?? throw new InvalidOperationException($"ConnectionStrings:{options.Value.ConnectionStringName} is not configured.");

    /// <summary>The report definition with the real connection string, ready for Bold's writer or viewer.</summary>
    public MemoryStream Open(string rdlPath)
    {
        var rdl = File.ReadAllText(rdlPath).Replace(
            $"<ConnectString>{Placeholder}</ConnectString>",
            $"<ConnectString>{System.Security.SecurityElement.Escape(ConnectionString)}</ConnectString>",
            StringComparison.Ordinal);
        return new MemoryStream(System.Text.Encoding.UTF8.GetBytes(rdl));
    }

    public List<DataSourceCredentials> For(IEnumerable<string> dataSourceNames) =>
        dataSourceNames.Select(n => new DataSourceCredentials { Name = n, ConnectionString = ConnectionString }).ToList();
}

public sealed class BoldReportRenderer(
    IReportCatalog catalog,
    ReportDataSources dataSources,
    ChartBrowser chartBrowser,
    IOptions<BoldReportsOptions> options,
    ILogger<BoldReportRenderer> log) : IReportRenderer
{
    private readonly BoldReportsOptions _opt = options.Value;

    public async Task<RenderedReport> RenderAsync(string reportName, ReportFormat format,
        IReadOnlyCollection<KeyValuePair<string, string?>> parameters, CancellationToken ct)
    {
        var path = catalog.Find(reportName) ?? throw new KeyNotFoundException($"There is no report named '{reportName}'.");
        var name = Path.GetFileNameWithoutExtension(path);
        var (writerFormat, contentType, ext) = format switch
        {
            ReportFormat.Pdf => (WriterFormat.PDF, "application/pdf", "pdf"),
            ReportFormat.Excel => (WriterFormat.Excel, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "xlsx"),
            ReportFormat.Word => (WriterFormat.Word, "application/vnd.openxmlformats-officedocument.wordprocessingml.document", "docx"),
            ReportFormat.PowerPoint => (WriterFormat.PPT, "application/vnd.openxmlformats-officedocument.presentationml.presentation", "pptx"),
            ReportFormat.Csv => (WriterFormat.CSV, "text/csv", "csv"),
            _ => (WriterFormat.HTML, "text/html", "html"),
        };

        using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        cts.CancelAfter(TimeSpan.FromSeconds(_opt.TimeoutSeconds));

        // ReportWriter is synchronous (and blocks on the chart browser), so it runs on a worker thread.
        var bytes = await Task.Run(() =>
        {
            var streams = new List<Stream>();
            try
            {
                using var writer = new ReportWriter { ReportProcessingMode = ProcessingMode.Remote };
                using var cancel = cts.Token.Register(writer.Cancel);
                string? error = null;
                writer.ReportErrorOccurred += (_, e) =>
                {
                    // The unlicensed engine reports its license notice through this event; it is not a render failure.
                    if (e.Message?.Contains("\"IsLicenseExpire\"", StringComparison.Ordinal) == true) return;
                    error ??= e.Exception?.Message ?? e.Message ?? e.ErrorDetail;
                    log.LogError(e.Exception, "Report {Report} failed in {Class}.{Method}: {Message} {Detail}",
                        name, e.ClassName, e.MethodName, e.Message, e.ErrorDetail);
                };

                // Subreports must be registered before the main report is loaded, or Bold reports them as missing (RE0445).
                foreach (var (subName, subPath) in catalog.SubreportsOf(path))
                {
                    var sub = dataSources.Open(subPath);
                    streams.Add(sub);
                    writer.LoadSubreport(subName, sub);
                }
                var report = dataSources.Open(path);
                streams.Add(report);
                writer.LoadReport(report);

                writer.SetDataSourceCredentials(dataSources.For(writer.GetDataSources().Select(d => d.Name)));
                if (parameters.Count > 0) writer.SetParameters(ToBoldParameters(parameters));
                if (_opt.ChartExport.Enabled)
                {
                    writer.ExportResources = chartBrowser.ExportResources();
                    writer.ExportSettings = chartBrowser.ExportSettings();
                }

                using var output = new MemoryStream();
                writer.Save(output, writerFormat);
                cts.Token.ThrowIfCancellationRequested();
                if (error is not null) throw new InvalidOperationException($"Report {name} could not be rendered: {error}");
                return output.ToArray();
            }
            finally
            {
                foreach (var s in streams) s.Dispose();
            }
        }, cts.Token);

        return new RenderedReport(bytes, contentType, $"{name}.{ext}");
    }

    internal static List<ReportParameter> ToBoldParameters(IEnumerable<KeyValuePair<string, string?>> parameters) =>
        parameters.GroupBy(p => p.Key, StringComparer.OrdinalIgnoreCase)
            .Select(g => new ReportParameter { Name = g.Key, Values = g.Select(p => p.Value).ToList()! })
            .ToList();
}
