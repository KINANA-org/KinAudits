namespace KinAudits.Infrastructure.Reporting;

/// <summary>
/// Bold Reports replaces SSRS as the reporting engine. The 66 legacy RDL reports run inside the API
/// (Reporting/Reports, converted by tools/convert-rdl-to-bold.py), so there is no report server to run.
/// </summary>
public sealed class BoldReportsOptions
{
    public const string Section = "BoldReports";

    /// <summary>
    /// Bold Reports license key. Without it every page shows a "license not registered" message.
    /// Keep it out of appsettings.json: use user secrets in development and an environment variable
    /// (BoldReports__LicenseKey) on the server.
    /// </summary>
    public string? LicenseKey { get; set; }

    /// <summary>
    /// The engine checks the key online (websiteapiv2.boldbi.com) unless this is on. Turn it on for a server
    /// without internet access, if your license allows offline validation.
    /// </summary>
    public bool OfflineLicenseValidation { get; set; }

    /// <summary>Folder that holds the .rdl files. Empty = the Reporting/Reports folder next to the API's binaries.</summary>
    public string? ReportsPath { get; set; }

    /// <summary>Name of the connection string the reports query (ConnectionStrings section).</summary>
    public string ConnectionStringName { get; set; } = "RetailAudit";

    /// <summary>How long one server-side render may take.</summary>
    public int TimeoutSeconds { get; set; } = 300;

    public ChartExportOptions ChartExport { get; set; } = new();
}

/// <summary>
/// Charts, gauges and other data visualizations only reach server-side exports (PDF, Word, Excel, ...)
/// through a headless Chromium driven by Playwright. The interactive viewer draws charts in the user's browser
/// and needs none of this.
/// </summary>
public sealed class ChartExportOptions
{
    /// <summary>Off = exported files carry tables and text but no charts.</summary>
    public bool Enabled { get; set; } = true;

    /// <summary>
    /// chrome.exe (or chrome / headless_shell on Linux) to use. Empty = the browser Playwright installed
    /// (pwsh bin/playwright.ps1 install chromium, or %LOCALAPPDATA%\ms-playwright).
    /// </summary>
    public string? BrowserExecutablePath { get; set; }

    /// <summary>
    /// Bold's viewer scripts that the headless browser loads to draw a chart. They must match the
    /// BoldReports.Net.Core version; the server needs to reach them (or host copies and point these at them).
    /// </summary>
    public List<string> Scripts { get; set; } =
    [
        "https://cdn.boldreports.com/16.1.13/scripts/v2.0/common/bold.reports.common.min.js",
        "https://cdn.boldreports.com/16.1.13/scripts/v2.0/common/bold.reports.widgets.min.js",
        "https://cdn.boldreports.com/16.1.13/scripts/v2.0/bold.report-viewer.min.js",
    ];

    public List<string> DependentScripts { get; set; } =
    [
        "https://cdnjs.cloudflare.com/ajax/libs/jquery/3.6.0/jquery.min.js",
    ];

    /// <summary>How long the browser may take to draw one chart.</summary>
    public int ChartTimeoutSeconds { get; set; } = 60;
}
