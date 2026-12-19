using BoldReports.Web.ReportViewer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Caching.Memory;
using Newtonsoft.Json;
using KinAudits.Api.Infrastructure;
using KinAudits.Infrastructure.Reporting;

namespace KinAudits.Api.Controllers;

/// <summary>
/// Service behind the Bold Reports viewer in the Angular app (replaces ReportViewer in remote mode against SSRS).
/// The viewer posts every action to {serviceUrl}/PostReportAction with the user's bearer token; Bold's own helper
/// does the work and keeps the open report in the memory cache.
/// </summary>
[ApiController]
[Route("api/report-viewer")]
[Authorize(Policy = Policies.BackOffice)]
public sealed class ReportViewerController(
    IMemoryCache cache, IReportCatalog catalog, ReportDataSources dataSources, ChartBrowser chartBrowser,
    Microsoft.Extensions.Options.IOptions<BoldReportsOptions> options)
    : ControllerBase, IReportController
{
    /// <summary>Names of the reports the viewer can open.</summary>
    [HttpGet("reports")]
    public IReadOnlyList<string> Reports() => catalog.Names;

    [HttpPost("PostReportAction")]
    public async Task<object> PostReportAction()
    {
        // Bold's helper expects Newtonsoft values (JObject/JArray), not System.Text.Json's, so the body is read here
        // instead of through the API's JSON input formatter.
        using var reader = new StreamReader(Request.Body);
        var json = await reader.ReadToEndAsync(HttpContext.RequestAborted);
        var body = JsonConvert.DeserializeObject<Dictionary<string, object>>(json) ?? [];
        return ReportHelper.ProcessReport(body, this, cache);
    }

    // Images and the export download are requested by <img src> and a plain form post, which cannot carry the bearer
    // token. They only act on a report an authenticated PostReportAction already opened, addressed by its random key.
    [AllowAnonymous]
    [HttpGet("GetResource")]
    public object GetResource([FromQuery] ReportResource resource) => ReportHelper.GetResource(resource, this, cache);

    [AllowAnonymous]
    [HttpPost("PostFormReportAction")]
    public object PostFormReportAction() => ReportHelper.ProcessReport(null, this, cache);

    // ---- IReportController callbacks (ReportHelper calls these; they are not endpoints) ----

    [NonAction]
    object IReportController.PostReportAction(Dictionary<string, object> jsonResult) => ReportHelper.ProcessReport(jsonResult, this, cache);

    [NonAction]
    public void OnInitReportOptions(ReportViewerOptions reportOption)
    {
        var model = reportOption.ReportModel;
        var path = catalog.Find(model.ReportPath)
            ?? throw new FileNotFoundException($"There is no report named '{model.ReportPath}'.");
        model.ProcessingMode = ProcessingMode.Remote;
        model.Stream = dataSources.Open(path);
        model.DataSourceCredentials = dataSources.For(DataSourceNames(path));
        // Exports from the viewer (PDF, Word, ...) draw charts with the same headless browser as server renders.
        if (options.Value.ChartExport.Enabled)
        {
            model.ExportResources = chartBrowser.ExportResources();
            model.ExportSettings = chartBrowser.ExportSettings();
        }

        // A subreport (VisitLog's per-visit sections) comes back through here with SubReportModel set: the viewer
        // asks for it by the name the parent RDL gives, which the catalog resolves like any report.
        if (reportOption.SubReportModel is { } sub)
        {
            var subPath = catalog.Find(sub.ReportPath)
                ?? throw new FileNotFoundException($"There is no subreport named '{sub.ReportPath}'.");
            sub.Stream = dataSources.Open(subPath);
            sub.DataSourceCredentials = dataSources.For(DataSourceNames(subPath));
        }
    }

    [NonAction]
    public void OnReportLoaded(ReportViewerOptions reportOption) { }

    private static IEnumerable<string> DataSourceNames(string rdlPath) =>
        System.Xml.Linq.XDocument.Load(rdlPath).Descendants()
            .Where(e => e.Name.LocalName == "DataSource")
            .Select(e => (string?)e.Attribute("Name"))
            .OfType<string>();
}
