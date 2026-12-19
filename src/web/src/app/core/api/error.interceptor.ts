import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { Injector, inject } from '@angular/core';
import { MatSnackBar } from '@angular/material/snack-bar';
import { TranslateService } from '@ngx-translate/core';
import { catchError, throwError } from 'rxjs';

/** Shows RFC 7807 problem details from the API as a snackbar (validation errors are left to forms). */
export const errorInterceptor: HttpInterceptorFn = (req, next) => {
  // Resolved lazily: TranslateService loads its files through HttpClient, so injecting it here eagerly
  // would create a circular dependency (NG0200).
  const injector = inject(Injector);
  if (req.url.startsWith('/i18n/')) return next(req);
  return next(req).pipe(
    catchError((err: unknown) => {
      if (err instanceof HttpErrorResponse && err.status !== 401 && !(err.status === 400 && err.error?.errors)) {
        const snack = injector.get(MatSnackBar);
        const t = injector.get(TranslateService);
        const msg = err.error?.title ?? (err.status === 0 ? t.instant('errors.offline') : t.instant('errors.unexpected'));
        snack.open(msg, t.instant('common.close'), { duration: 6000, panelClass: 'snack-error' });
      }
      return throwError(() => err);
    }),
  );
};

/** Maps a 400 problem-details response onto { field: message } for reactive forms. */
export function fieldErrors(err: unknown): Record<string, string> {
  if (!(err instanceof HttpErrorResponse) || !err.error?.errors) return {};
  const out: Record<string, string> = {};
  for (const [k, v] of Object.entries(err.error.errors as Record<string, string[]>)) out[k] = v.join(' / ');
  return out;
}
