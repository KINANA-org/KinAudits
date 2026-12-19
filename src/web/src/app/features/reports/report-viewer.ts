import { HttpClient } from '@angular/common/http';
import { Component, computed, DOCUMENT, inject, OnInit, signal } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { BoldReportViewerModule } from '@boldreports/angular-reporting-components';
import { TranslatePipe } from '@ngx-translate/core';
import { map } from 'rxjs';
import { AuthService } from '../../core/auth/auth.service';

const VIEWER_CSS_ID = 'bold-report-viewer-css';

/**
 * Bold Reports viewer for the 66 legacy RDL reports (formerly SSRS ReportViewer in remote mode).
 * The viewer draws charts in the browser, shows each report's parameter pane, and exports through the API
 * (api/report-viewer). Its 11 MB of scripts load only with this lazy route (bold-reports-loader.ts).
 */
@Component({
  selector: 'ra-report-viewer',
  imports: [FormsModule, TranslatePipe, MatFormFieldModule, MatSelectModule, MatInputModule, MatIconModule, BoldReportViewerModule],
  template: `
    <div class="page viewer-page">
      <header class="page-header">
        <div>
          <h1>{{ 'reportViewer.title' | translate }}</h1>
          <p class="muted">{{ 'reportViewer.subtitle' | translate }}</p>
        </div>
        <mat-form-field class="picker" subscriptSizing="dynamic">
          <mat-label>{{ 'reportViewer.report' | translate }}</mat-label>
          <mat-select [ngModel]="report()" (ngModelChange)="open($event)">
            <mat-option class="search-option" disabled>
              <input matInput [placeholder]="'reportViewer.search' | translate" [ngModel]="filter()" (ngModelChange)="filter.set($event)"
                     (keydown)="$event.stopPropagation()" (click)="$event.stopPropagation()" />
            </mat-option>
            @for (name of shown(); track name) { <mat-option [value]="name">{{ name }}</mat-option> }
          </mat-select>
        </mat-form-field>
      </header>

      @if (token(); as t) {
        <!-- One viewer per report: re-created when the report changes. -->
        @for (r of selected(); track r) {
          <bold-reportviewer id="reportViewer" class="viewer"
                             reportServiceUrl="/api/report-viewer"
                             [reportPath]="r"
                             [serviceAuthorizationToken]="'bearer ' + t"
                             processingMode="Remote"
                             [parameters]="parameters()"
                             [isResponsive]="true">
          </bold-reportviewer>
        } @empty {
          <div class="card empty">
            <mat-icon>assessment</mat-icon>
            <p>{{ 'reportViewer.pick' | translate }}</p>
          </div>
        }
      }
    </div>
  `,
  styles: `
    .viewer-page { max-width: none; display: flex; flex-direction: column; height: 100%; }
    .picker { min-width: 360px; }
    .viewer { display: block; height: calc(100vh - 190px); min-height: 520px; }
    .empty { text-align: center; padding: 48px; }
    .empty mat-icon { font-size: 48px; width: 48px; height: 48px; }
  `,
})
export class ReportViewer implements OnInit {
  private readonly http = inject(HttpClient);
  private readonly auth = inject(AuthService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  private readonly document = inject(DOCUMENT);

  readonly reports = toSignal(this.http.get<string[]>('/api/report-viewer/reports'), { initialValue: [] });
  readonly report = toSignal(this.route.queryParamMap.pipe(map((q) => q.get('report'))), { initialValue: null });
  /**
   * Report parameters from the link: ?report=VisitLog&p.cityId=-99&p.startDate=2017-07-13 (repeat a name for a
   * multi-value parameter). Other screens can open a report already filtered; the user can still change them.
   */
  readonly parameters = toSignal(
    this.route.queryParamMap.pipe(
      map((q) =>
        q.keys.filter((k) => k.startsWith('p.')).map((k) => ({ name: k.slice(2), values: q.getAll(k) })),
      ),
    ),
    { initialValue: [] as { name: string; values: string[] }[] },
  );
  readonly filter = signal('');
  readonly shown = computed(() => {
    const f = this.filter().trim().toLowerCase();
    return f ? this.reports().filter((r) => r.toLowerCase().includes(f)) : this.reports();
  });
  readonly selected = computed(() => (this.report() ? [this.report()!] : []));
  /** Fresh access token for the viewer's calls (it cannot use the HTTP interceptor). */
  readonly token = signal<string | null>(null);

  ngOnInit(): void {
    this.loadViewerStyles();
    // Start with a fresh token so a long-open report does not hit an expired one at once.
    try {
      this.auth.refresh().subscribe({
        next: (r) => this.token.set(r.accessToken),
        error: () => this.token.set(this.auth.token),
      });
    } catch {
      this.token.set(this.auth.token);
    }
  }

  open(report: string): void {
    this.router.navigate([], { queryParams: { report }, replaceUrl: true });
  }

  /** The viewer theme (3 MB) is a lazy style bundle (angular.json), added once on first use. */
  private loadViewerStyles(): void {
    if (this.document.getElementById(VIEWER_CSS_ID)) return;
    const link = this.document.createElement('link');
    link.id = VIEWER_CSS_ID;
    link.rel = 'stylesheet';
    link.href = 'bold-report-viewer.css';
    this.document.head.appendChild(link);
  }
}
