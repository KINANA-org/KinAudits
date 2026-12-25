import { registerLicense } from '@syncfusion/ej2-base';

const CSS_ID = 'syncfusion-css';
let ready: Promise<void> | null = null;

/**
 * Prepares the Syncfusion screens once: loads the lazy "syncfusion" style bundle (angular.json, src/syncfusion-theme.scss)
 * and registers the licence key the API serves (Syncfusion:LicenseKey). Without a key the components still work and show
 * Syncfusion's licence banner. `fetchKey` is the caller's authenticated request.
 */
export function prepareSyncfusion(fetchKey: () => Promise<string>): Promise<void> {
  ready ??= (async () => {
    if (!document.getElementById(CSS_ID)) {
      const link = document.createElement('link');
      link.id = CSS_ID;
      link.rel = 'stylesheet';
      link.href = 'syncfusion.css';
      document.head.appendChild(link);
    }
    try {
      const key = await fetchKey();
      if (key) registerLicense(key);
    } catch {
      // The screen still renders; Syncfusion shows its licence banner.
    }
  })();
  return ready;
}
