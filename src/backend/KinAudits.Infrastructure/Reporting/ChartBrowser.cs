using BoldReports.Writer;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.Playwright;

namespace KinAudits.Infrastructure.Reporting;

/// <summary>
/// One headless Chromium shared by every server-side export. Bold Reports hands it a local HTML page that draws
/// a chart with Bold's viewer scripts and leaves the image data in #imagejsonData; starting Chromium costs seconds,
/// so it is started once, on first use, and every chart gets its own browser context.
/// </summary>
public sealed class ChartBrowser(IOptions<BoldReportsOptions> options, ILogger<ChartBrowser> log) : IAsyncDisposable
{
    private readonly ChartExportOptions _opt = options.Value.ChartExport;
    private readonly SemaphoreSlim _gate = new(1, 1);
    private IPlaywright? _playwright;
    private IBrowser? _browser;

    /// <summary>Bold's settings for drawing charts with this browser (ReportWriter and the viewer's exports).</summary>
    public ExportResources ExportResources() => new()
    {
        BrowserType = BoldReports.Writer.ExportResources.BrowserTypes.External,
        ResourcePath = Path.GetTempPath(),
        Scripts = [.. _opt.Scripts],
        DependentScripts = [.. _opt.DependentScripts],
    };

    public ExportSettings ExportSettings() => new PlaywrightExportSettings(this);

    public async Task<string> DrawAsync(string url)
    {
        var browser = await BrowserAsync();
        await using var context = await browser.NewContextAsync();
        var page = await context.NewPageAsync();
        var timeout = _opt.ChartTimeoutSeconds * 1000f;
        await page.GotoAsync(url, new() { Timeout = timeout });
        var data = page.Locator("#imagejsonData");
        await data.WaitForAsync(new() { State = WaitForSelectorState.Attached, Timeout = timeout });
        return await data.InnerTextAsync(new() { Timeout = timeout });
    }

    private async Task<IBrowser> BrowserAsync()
    {
        if (_browser is { IsConnected: true }) return _browser;
        await _gate.WaitAsync();
        try
        {
            if (_browser is { IsConnected: true }) return _browser;
            if (_browser is not null) await _browser.DisposeAsync();
            _playwright ??= await Playwright.CreateAsync();
            var launch = new BrowserTypeLaunchOptions { Headless = true };
            if (!string.IsNullOrWhiteSpace(_opt.BrowserExecutablePath)) launch.ExecutablePath = _opt.BrowserExecutablePath;
            _browser = await _playwright.Chromium.LaunchAsync(launch);
            log.LogInformation("Started headless Chromium {Version} for report chart export", _browser.Version);
            return _browser;
        }
        catch (PlaywrightException ex)
        {
            throw new InvalidOperationException(
                "Charts cannot be exported: Chromium did not start. Install it with 'pwsh bin/playwright.ps1 install chromium' " +
                "next to the API, set BoldReports:ChartExport:BrowserExecutablePath, or turn BoldReports:ChartExport:Enabled off.", ex);
        }
        finally
        {
            _gate.Release();
        }
    }

    public async ValueTask DisposeAsync()
    {
        if (_browser is not null) await _browser.DisposeAsync();
        _playwright?.Dispose();
        _gate.Dispose();
    }
}

/// <summary>Plugs <see cref="ChartBrowser"/> into Bold's ReportWriter (ExportResources.BrowserType = External).</summary>
internal sealed class PlaywrightExportSettings(ChartBrowser browser) : ExportSettings
{
    public override Task<string> GetImageFromHTMLAsync(string url) => browser.DrawAsync(url);

    // ReportWriter.Save is synchronous and runs on a worker thread (BoldReportRenderer), so blocking here is safe.
    public override string GetImageFromHTML(string url) => browser.DrawAsync(url).GetAwaiter().GetResult();
}
