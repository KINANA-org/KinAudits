/**
 * Loads Bold Reports' viewer scripts in the order they need. They are jQuery plugins that read window.jQuery
 * when they run, and they must run one after another (common → widgets → viewer). Static imports do not
 * guarantee either once the bundler pre-bundles each package, so they are imported here, in sequence,
 * by the viewer route before its component loads. They land in lazy chunks, never in the initial bundle.
 */
let loading: Promise<void> | null = null;

export function loadBoldReports(): Promise<void> {
  loading ??= (async () => {
    const { default: jquery } = await import('jquery');
    const w = window as unknown as Record<string, unknown>;
    w['jQuery'] = jquery;
    w['$'] = jquery;
    await import('@boldreports/javascript-reporting-controls/Scripts/v2.0/common/bold.reports.common.min');
    await import('@boldreports/javascript-reporting-controls/Scripts/v2.0/common/bold.reports.widgets.min');
    await import('@boldreports/javascript-reporting-controls/Scripts/v2.0/bold.report-viewer.min');
  })();
  return loading;
}
