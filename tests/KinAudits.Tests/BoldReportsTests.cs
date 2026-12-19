using System.Xml.Linq;
using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging.Abstractions;
using Microsoft.Extensions.Options;
using KinAudits.Infrastructure.Reporting;
using Xunit.Abstractions;

namespace KinAudits.Tests;

/// <summary>
/// The 66 legacy SSRS reports, converted for Bold Reports (tools/convert-rdl-to-bold.py).
/// The render test runs every report against the restored legacy sandbox, charts included (headless Chromium).
/// </summary>
public sealed class BoldReportsTests(ITestOutputHelper output)
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private static readonly IOptions<BoldReportsOptions> Options = Microsoft.Extensions.Options.Options.Create(new BoldReportsOptions());
    private static readonly ReportCatalog Catalog = new(Options);

    public static TheoryData<string> AllReports() => [.. new ReportCatalog(Options).Names];

    /// <summary>
    /// Legacy reports that fail in the database, exactly as they did under SSRS (docs/business-rules/04 §3):
    /// their procedures are missing from the schema, or the RDL never sends a parameter the procedure requires.
    /// </summary>
    private static readonly Dictionary<string, string> KnownLegacyFailures = new(StringComparer.OrdinalIgnoreCase)
    {
        ["--Brand_Faces_Chart"] = "RPT_CompetitveBrand_Shelf_All",
        ["Brand_Faces_Detail"] = "RPT_CompetitveBrand_Shelf_All",
        ["--Products_Shelves_All_Detail"] = "Product_Shelf_Share_All_Table",
        ["Products_Total_Faces_Detail"] = "Product_Shelf_Share_All_Table",
        ["Manufacturers_CoolersCount_Detail"] = "RPT_Manufacturer_Cooler_Count_Detail",
        ["--Products_Shelves_Faces_Chart_All"] = "@productId",
    };

    [Fact]
    public void Catalog_holds_the_legacy_reports()
    {
        // 66 in the legacy project; the three "Brands_NumVal_Chart - Backup*" copies are converted too but .gitignore
        // keeps them out of the repository, so a fresh clone has 63. No report template uses them.
        Assert.Equal(63, Catalog.Names.Count(n => !n.Contains("- Backup", StringComparison.OrdinalIgnoreCase)));
        Assert.Contains("Followup", Catalog.Names);
        Assert.Contains("Products_Availability_Chart", Catalog.Names);
    }

    [Fact]
    public async Task Every_report_template_in_the_database_has_a_report()
    {
        if (!await CanConnectAsync()) { output.WriteLine("Skipped: the legacy sandbox database is not reachable."); return; }
        await using var c = new SqlConnection(Cs);
        await c.OpenAsync();
        await using var cmd = new SqlCommand("SELECT DISTINCT reportTemplateKey FROM reportTemplates", c);
        await using var r = await cmd.ExecuteReaderAsync();
        var keys = new List<string>();
        while (await r.ReadAsync()) keys.Add(r.GetString(0));
        Assert.NotEmpty(keys);
        Assert.All(keys, k => Assert.NotNull(Catalog.Find(k)));
    }

    [Theory]
    [InlineData("/RetailAuditReports/Followup")]
    [InlineData("followup.rdl")]
    [InlineData("Followup")]
    public void Find_accepts_legacy_paths_and_file_names(string name) => Assert.NotNull(Catalog.Find(name));

    [Theory]
    [InlineData("..\\..\\appsettings")]
    [InlineData("../KinAudits.Api.dll")]
    [InlineData("Missing_Report")]
    [InlineData("")]
    public void Find_never_resolves_outside_the_catalog(string name) => Assert.Null(Catalog.Find(name));

    [Theory]
    [MemberData(nameof(AllReports))]
    public void Every_report_embeds_its_data_source(string report)
    {
        var doc = XDocument.Load(Catalog.Find(report)!);
        var sources = doc.Descendants().Where(e => e.Name.LocalName == "DataSource").ToList();
        Assert.NotEmpty(sources);
        Assert.All(sources, s =>
        {
            Assert.DoesNotContain(s.Elements(), e => e.Name.LocalName == "DataSourceReference");
            var provider = s.Descendants().Single(e => e.Name.LocalName == "DataProvider");
            Assert.Equal("SQL", provider.Value);
        });
        // Every dataset still calls a stored procedure through an embedded source.
        var names = sources.Select(s => (string)s.Attribute("Name")!).ToHashSet();
        Assert.All(doc.Descendants().Where(e => e.Name.LocalName == "DataSourceName"), d => Assert.Contains(d.Value, names));
    }

    [Fact]
    public void Visit_log_subreports_resolve_recursively()
    {
        var subs = Catalog.SubreportsOf(Catalog.Find("VisitLog")!).Select(s => s.Name).ToList();
        Assert.Equal(["VisitLog_Manufacturers", "VisitLog_Coolers", "VisitLog_Brands", "VisitLog_Products"], subs);
    }

    [Theory]
    [MemberData(nameof(AllReports))]
    public async Task Every_report_renders_to_pdf_against_the_sandbox(string report)
    {
        if (!await CanConnectAsync()) { output.WriteLine("Skipped: the legacy sandbox database is not reachable."); return; }

        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["ConnectionStrings:RetailAudit"] = Cs }).Build();
        await using var browser = new ChartBrowser(Options, NullLogger<ChartBrowser>.Instance);
        var renderer = new BoldReportRenderer(Catalog, new ReportDataSources(config, Options), browser, Options, NullLogger<BoldReportRenderer>.Instance);

        var started = DateTime.UtcNow;
        var parameters = SmokeParameters(Catalog.Find(report)!);
        if (KnownLegacyFailures.TryGetValue(report, out var cause))
        {
            var ex = await Assert.ThrowsAsync<InvalidOperationException>(() => renderer.RenderAsync(report, ReportFormat.Pdf, parameters, CancellationToken.None));
            Assert.Contains(cause, ex.Message);
            output.WriteLine($"{report}: fails as under SSRS: {ex.Message}");
            return;
        }
        var file = await renderer.RenderAsync(report, ReportFormat.Pdf, parameters, CancellationToken.None);

        Assert.Equal("application/pdf", file.ContentType);
        Assert.StartsWith("%PDF", System.Text.Encoding.ASCII.GetString(file.Content, 0, 4));
        output.WriteLine($"{report}: {file.Content.Length:N0} bytes in {(DateTime.UtcNow - started).TotalSeconds:N1}s");
    }

    [Fact]
    public async Task Visit_log_renders_its_subreports_with_answers()
    {
        if (!await CanConnectAsync()) { output.WriteLine("Skipped: the legacy sandbox database is not reachable."); return; }

        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["ConnectionStrings:RetailAudit"] = Cs }).Build();
        await using var browser = new ChartBrowser(Options, NullLogger<ChartBrowser>.Instance);
        var renderer = new BoldReportRenderer(Catalog, new ReportDataSources(config, Options), browser, Options, NullLogger<BoldReportRenderer>.Instance);
        // 13 July 2017 holds four completed visits in the sandbox.
        var parameters = new[] { "campaignId", "cityId", "regionId", "districtId", "chainId", "outletTypeId", "outletId" }
            .Select(n => KeyValuePair.Create(n, (string?)"-99"))
            .Append(KeyValuePair.Create("startDate", (string?)"2017-07-13"))
            .Append(KeyValuePair.Create("endDate", (string?)"2017-07-14"))
            .ToList();

        var file = await renderer.RenderAsync("VisitLog", ReportFormat.Html, parameters, CancellationToken.None);
        var html = System.Text.Encoding.UTF8.GetString(file.Content);

        Assert.Contains("Number of Visits :4", System.Net.WebUtility.HtmlDecode(System.Text.RegularExpressions.Regex.Replace(html, "<[^>]+>", "")));
        Assert.DoesNotContain("Error#", html);
        Assert.Contains("Top Shop", html); // a manufacturer answer, from VisitLog_Manufacturers
    }

    /// <summary>
    /// A value for every parameter the report declares, chosen the way the client portal filled them:
    /// -99 means "all" for ids, the two schedules that hold visits in the sandbox, the first presentation and calculation.
    /// </summary>
    private static List<KeyValuePair<string, string?>> SmokeParameters(string rdlPath)
    {
        var result = new List<KeyValuePair<string, string?>>();
        foreach (var p in XDocument.Load(rdlPath).Descendants().Where(e => e.Name.LocalName == "ReportParameter"))
        {
            var name = (string)p.Attribute("Name")!;
            var type = p.Elements().First(e => e.Name.LocalName == "DataType").Value;
            string value = name.ToLowerInvariant() switch
            {
                "fromscheduleid" => "713",
                "toscheduleid" or "scheduleid" => "736",
                "presentationformid" or "calculationmethodid" or "groupedby" or "chartid" or "detail" => "1",
                "answer" => "نعم",
                "startdate" => "2020-01-01",
                "enddate" => "2030-12-31",
                // Id parameters typed String carry comma lists (brandId, productId, questionId "q1,q2"); -99 is "all".
                var n when n.EndsWith("id") || n.EndsWith("id1") || n.EndsWith("id2") => "-99",
                _ => type switch { "Integer" => "-99", "DateTime" => "2020-01-01", _ => "All" },
            };
            result.Add(KeyValuePair.Create(name, (string?)value));
        }
        return result;
    }

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }
}
