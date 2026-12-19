import { DatePipe, DecimalPipe, PercentPipe } from '@angular/common';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Component, ElementRef, effect, inject, signal, viewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatDialog } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatPaginatorModule, PageEvent } from '@angular/material/paginator';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatTableModule } from '@angular/material/table';
import { MatTabsModule } from '@angular/material/tabs';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { BarController, BarElement, CategoryScale, Chart, Legend, LinearScale, Tooltip } from 'chart.js';
import { finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { PlanningService, VisitReviewRow, VisitStatus } from '../planning/planning.service';
import { VisitDetail } from '../planning/visit-review';
import { saveBlob } from './download';

Chart.register(BarController, BarElement, CategoryScale, LinearScale, Tooltip, Legend);

interface ReportMonth { scheduleId: number; year: number; month: number; monthName: string; monthNameEn: string }
interface FollowUpMonth { scheduleId: number; year: number; month: number; done: number; notDone: number }
interface FollowUpRow { employeeId: number; employeeName: string; done: number; notDone: number; months: FollowUpMonth[] }
interface FollowUpResult { rows: FollowUpRow[]; done: number; notDone: number }

/**
 * Back-office reports (legacy ClientSite/CustomizedReports/FollowUp.aspx and VisitsLog.aspx, RPT-090/091/118/119).
 * Both run on the API's own queries; neither needs the report server.
 */
@Component({
  selector: 'ra-reports',
  imports: [
    FormsModule, DatePipe, DecimalPipe, PercentPipe, TranslatePipe, MatTabsModule, MatFormFieldModule, MatSelectModule, MatInputModule,
    MatButtonModule, MatIconModule, MatTableModule, MatPaginatorModule, MatProgressBarModule, MatTooltipModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.reports' | translate }}</h1>
          <p class="muted">{{ 'reportsPage.subtitle' | translate }}</p>
        </div>
      </header>

      <mat-tab-group mat-stretch-tabs="false" animationDuration="0ms">
        <!-- ============================== surveyors follow-up ============================== -->
        <mat-tab [label]="'reportsPage.followUp' | translate">
          <section class="card filters">
            <div class="form-grid">
              <mat-form-field>
                <mat-label>{{ 'reportsPage.fromMonth' | translate }}</mat-label>
                <mat-select [(ngModel)]="fu.fromScheduleId">
                  @for (m of months(); track m.scheduleId) { <mat-option [value]="m.scheduleId">{{ monthLabel(m) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'reportsPage.toMonth' | translate }}</mat-label>
                <mat-select [(ngModel)]="fu.toScheduleId">
                  @for (m of months(); track m.scheduleId) { <mat-option [value]="m.scheduleId">{{ monthLabel(m) }}</mat-option> }
                </mat-select>
                @if (fuError()) { <mat-hint class="error">{{ fuError() }}</mat-hint> }
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.deal' | translate }}</mat-label>
                <mat-select [ngModel]="fu.dealId" (ngModelChange)="pickDeal(fu, $event)">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of deals(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
                <mat-select [(ngModel)]="fu.campaignId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of fuCampaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.surveyor' | translate }}</mat-label>
                <mat-select [(ngModel)]="fu.employeeId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (s of surveyors(); track s.id) { <mat-option [value]="s.id">{{ s.name }}</mat-option> }
                </mat-select>
              </mat-form-field>
            </div>
            <div class="filter-actions">
              <button mat-flat-button (click)="runFollowUp()" [disabled]="!fu.fromScheduleId || !fu.toScheduleId">
                <mat-icon>play_arrow</mat-icon>{{ 'reportsPage.run' | translate }}
              </button>
            </div>
          </section>

          @if (fuLoading()) { <mat-progress-bar mode="indeterminate" /> }
          @if (followUp(); as r) {
            <section class="kpis">
              <div class="card kpi ok"><mat-icon>task_alt</mat-icon><b>{{ r.done | number }}</b><span>{{ 'reportsPage.done' | translate }}</span></div>
              <div class="card kpi warn"><mat-icon>pending_actions</mat-icon><b>{{ r.notDone | number }}</b><span>{{ 'reportsPage.notDone' | translate }}</span></div>
              <div class="card kpi"><mat-icon>speed</mat-icon><b>{{ (r.done + r.notDone ? r.done / (r.done + r.notDone) : 0) | percent: '1.0-1' }}</b><span>{{ 'dashboard.completion' | translate }}</span></div>
              <div class="card kpi"><mat-icon>badge</mat-icon><b>{{ r.rows.length | number }}</b><span>{{ 'reportsPage.surveyors' | translate }}</span></div>
            </section>
            @if (r.rows.length) {
              <section class="card">
                <div class="chart" [style.height.px]="60 + r.rows.length * 34"><canvas #fuChart></canvas></div>
              </section>
              <section class="card table-card">
                <table mat-table [dataSource]="r.rows">
                  <ng-container matColumnDef="surveyor">
                    <th mat-header-cell *matHeaderCellDef>{{ 'planning.surveyor' | translate }}</th>
                    <td mat-cell *matCellDef="let s">{{ s.employeeName }}</td>
                  </ng-container>
                  <ng-container matColumnDef="months">
                    <th mat-header-cell *matHeaderCellDef>{{ 'reportsPage.byMonth' | translate }}</th>
                    <td mat-cell *matCellDef="let s">
                      @for (m of s.months; track m.scheduleId) {
                        <span class="month-chip" [matTooltip]="('reportsPage.done' | translate) + ' ' + m.done + ' · ' + ('reportsPage.notDone' | translate) + ' ' + m.notDone">
                          {{ m.month }}/{{ m.year }}: <b>{{ m.done }}</b>/{{ m.done + m.notDone }}
                        </span>
                      }
                    </td>
                  </ng-container>
                  <ng-container matColumnDef="done">
                    <th mat-header-cell *matHeaderCellDef class="num">{{ 'reportsPage.done' | translate }}</th>
                    <td mat-cell *matCellDef="let s" class="num">{{ s.done | number }}</td>
                  </ng-container>
                  <ng-container matColumnDef="notDone">
                    <th mat-header-cell *matHeaderCellDef class="num">{{ 'reportsPage.notDone' | translate }}</th>
                    <td mat-cell *matCellDef="let s" class="num">{{ s.notDone | number }}</td>
                  </ng-container>
                  <ng-container matColumnDef="rate">
                    <th mat-header-cell *matHeaderCellDef class="num">{{ 'dashboard.completion' | translate }}</th>
                    <td mat-cell *matCellDef="let s" class="num">{{ (s.done + s.notDone ? s.done / (s.done + s.notDone) : 0) | percent: '1.0-0' }}</td>
                  </ng-container>
                  <tr mat-header-row *matHeaderRowDef="fuCols"></tr>
                  <tr mat-row *matRowDef="let r; columns: fuCols"></tr>
                </table>
              </section>
            } @else {
              <section class="card empty muted">{{ 'common.noData' | translate }}</section>
            }
          }
        </mat-tab>

        <!-- ============================== visits log ============================== -->
        <mat-tab [label]="'reportsPage.visitLog' | translate">
          <section class="card filters">
            <div class="form-grid">
              <mat-form-field>
                <mat-label>{{ 'planning.deal' | translate }}</mat-label>
                <mat-select [ngModel]="vl.dealId" (ngModelChange)="pickDeal(vl, $event)">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of deals(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
                <mat-select [(ngModel)]="vl.campaignId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of vlCampaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.surveyor' | translate }}</mat-label>
                <mat-select [(ngModel)]="vl.employeeId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (s of surveyors(); track s.id) { <mat-option [value]="s.id">{{ s.name }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.city' | translate }}</mat-label>
                <mat-select [(ngModel)]="vl.cityId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of cities(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.chain' | translate }}</mat-label>
                <mat-select [(ngModel)]="vl.chainId">
                  <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                  @for (c of chains(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                </mat-select>
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.endedFrom' | translate }}</mat-label>
                <input matInput type="date" [(ngModel)]="vl.dateFrom" [max]="vl.dateTo" />
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.endedTo' | translate }}</mat-label>
                <input matInput type="date" [(ngModel)]="vl.dateTo" [min]="vl.dateFrom" />
              </mat-form-field>
            </div>
            <div class="filter-actions">
              <button mat-stroked-button (click)="exportLog()" [disabled]="exporting() || !vlTotal()">
                <mat-icon>download</mat-icon>{{ 'reportsPage.exportExcel' | translate }}
              </button>
              <button mat-flat-button (click)="runLog()"><mat-icon>search</mat-icon>{{ 'common.search' | translate }}</button>
            </div>
          </section>

          @if (vlLoading() || exporting()) { <mat-progress-bar mode="indeterminate" /> }
          @if (vlRan()) {
            <p class="muted count">{{ 'reportsPage.visitCount' | translate: { n: vlTotal() } }}
              @if (vlTotal() > limit) { · {{ 'reportsPage.exportLimit' | translate: { n: limit } }} }</p>
            <section class="card table-card">
              <div class="table-scroll">
                <table mat-table [dataSource]="vlRows()">
                  <ng-container matColumnDef="outlet">
                    <th mat-header-cell *matHeaderCellDef>{{ 'planning.outlet' | translate }}</th>
                    <td mat-cell *matCellDef="let r">{{ lang.pick(r.outletName, r.outletNameEn) }}
                      <div class="muted small">{{ r.outletTypeName }}@if (r.chainName) { · {{ r.chainName }} }</div></td>
                  </ng-container>
                  <ng-container matColumnDef="location">
                    <th mat-header-cell *matHeaderCellDef>{{ 'planning.location' | translate }}</th>
                    <td mat-cell *matCellDef="let r">{{ r.districtName }}<div class="muted small">{{ r.cityName }} · {{ r.regionName }}</div></td>
                  </ng-container>
                  <ng-container matColumnDef="surveyor">
                    <th mat-header-cell *matHeaderCellDef>{{ 'planning.surveyor' | translate }}</th>
                    <td mat-cell *matCellDef="let r">{{ r.employeeName }}</td>
                  </ng-container>
                  <ng-container matColumnDef="time">
                    <th mat-header-cell *matHeaderCellDef>{{ 'reportsPage.visitTime' | translate }}</th>
                    <td mat-cell *matCellDef="let r">{{ r.startTime | date: 'dd/MM/yyyy HH:mm' }}<div class="muted small">→ {{ r.endTime | date: 'HH:mm' }}</div></td>
                  </ng-container>
                  <ng-container matColumnDef="actions">
                    <th mat-header-cell *matHeaderCellDef></th>
                    <td mat-cell *matCellDef="let r" class="actions">
                      <button mat-icon-button (click)="view(r)" [matTooltip]="'planning.view' | translate"><mat-icon>visibility</mat-icon></button>
                    </td>
                  </ng-container>
                  <tr mat-header-row *matHeaderRowDef="vlCols; sticky: true"></tr>
                  <tr mat-row *matRowDef="let r; columns: vlCols"></tr>
                  <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="vlCols.length">{{ 'common.noData' | translate }}</td></tr>
                </table>
              </div>
              <mat-paginator [length]="vlTotal()" [pageIndex]="vlPage()" [pageSize]="20" [hidePageSize]="true" (page)="onPage($event)" />
            </section>
          }
        </mat-tab>
      </mat-tab-group>
    </div>
  `,
  styles: `
    .filters { margin: 16px 0; }
    .filter-actions { display: flex; justify-content: flex-end; gap: 8px; margin-top: 8px; }
    .error { color: var(--mat-sys-error); }
    .kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 16px; margin: 16px 0; }
    .kpi { display: grid; grid-template-columns: auto 1fr; grid-template-rows: auto auto; column-gap: 12px; align-items: center; }
    .kpi mat-icon { grid-row: span 2; font-size: 32px; width: 32px; height: 32px; color: var(--mat-sys-primary); }
    .kpi b { font-size: 1.6rem; line-height: 1.1; }
    .kpi span { opacity: .75; }
    .kpi.ok mat-icon { color: #2e7d32; }
    .kpi.warn mat-icon { color: var(--mat-sys-error); }
    .chart { position: relative; min-height: 160px; }
    section.card + section.card { margin-top: 16px; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 460px); min-height: 200px; }
    table { width: 100%; }
    .num { text-align: end; font-variant-numeric: tabular-nums; }
    .month-chip { display: inline-block; margin: 2px 6px 2px 0; padding: 2px 8px; border-radius: 12px; font-size: 12px;
      background: var(--mat-sys-surface-container-high); white-space: nowrap; }
    .empty { text-align: center; padding: 32px; }
    .count { margin: 0 0 8px; }
    .small { font-size: 12px; }
    .actions { text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
  `,
})
export class Reports {
  protected readonly lang = inject(LanguageService);
  private readonly http = inject(HttpClient);
  private readonly planning = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly t = inject(TranslateService);

  protected readonly limit = 500;
  protected readonly fuCols = ['surveyor', 'months', 'done', 'notDone', 'rate'];
  protected readonly vlCols = ['outlet', 'location', 'surveyor', 'time', 'actions'];

  protected readonly months = signal<ReportMonth[]>([]);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly surveyors = signal<LookupItem[]>([]);
  protected readonly cities = signal<LookupItem[]>([]);
  protected readonly chains = signal<LookupItem[]>([]);
  protected readonly fuCampaigns = signal<LookupItem[]>([]);
  protected readonly vlCampaigns = signal<LookupItem[]>([]);

  protected fu = { fromScheduleId: null as number | null, toScheduleId: null as number | null, dealId: null as number | null, campaignId: null as number | null, employeeId: null as number | null };
  protected readonly followUp = signal<FollowUpResult | null>(null);
  protected readonly fuLoading = signal(false);
  protected readonly fuError = signal<string | null>(null);
  private readonly canvas = viewChild<ElementRef<HTMLCanvasElement>>('fuChart');
  private chart?: Chart;

  protected vl = { dealId: null as number | null, campaignId: null as number | null, employeeId: null as number | null, cityId: null as number | null,
    chainId: null as number | null, dateFrom: '', dateTo: '' };
  private vlApplied = { ...this.vl };
  protected readonly vlRows = signal<VisitReviewRow[]>([]);
  protected readonly vlTotal = signal(0);
  protected readonly vlPage = signal(0);
  protected readonly vlRan = signal(false);
  protected readonly vlLoading = signal(false);
  protected readonly exporting = signal(false);

  constructor() {
    this.http.get<ReportMonth[]>('/api/reports/schedules').subscribe((m) => {
      this.months.set(m);
      // Default range: the three most recent months with visits.
      this.fu.toScheduleId = m[0]?.scheduleId ?? null;
      this.fu.fromScheduleId = m[Math.min(2, m.length - 1)]?.scheduleId ?? null;
      if (m.length) this.runFollowUp();
    });
    this.master.lookup('deals', null, true).subscribe((d) => this.deals.set(d));
    this.master.lookup('cities', null, true).subscribe((d) => this.cities.set(d));
    this.master.lookup('chains', null, true).subscribe((d) => this.chains.set(d));
    this.planning.surveyors().subscribe((s) => this.surveyors.set(s));
    this.planning.campaignOptions().subscribe((c) => { this.fuCampaigns.set(c); this.vlCampaigns.set(c); });

    effect(() => {
      const el = this.canvas();
      const r = this.followUp();
      const ar = this.lang.lang() === 'ar';
      this.chart?.destroy();
      if (!el || !r || !r.rows.length) return;
      const css = getComputedStyle(document.documentElement);
      this.chart = new Chart(el.nativeElement, {
        type: 'bar',
        data: {
          labels: r.rows.map((x) => x.employeeName),
          datasets: [
            { label: this.t.instant('reportsPage.done'), data: r.rows.map((x) => x.done), backgroundColor: '#2e7d32', borderRadius: 4 },
            { label: this.t.instant('reportsPage.notDone'), data: r.rows.map((x) => x.notDone), backgroundColor: css.getPropertyValue('--mat-sys-error').trim() || '#c62828', borderRadius: 4 },
          ],
        },
        options: {
          indexAxis: 'y', responsive: true, maintainAspectRatio: false,
          scales: { x: { stacked: true, reverse: ar }, y: { stacked: true, position: ar ? 'right' : 'left' } },
          plugins: { legend: { position: 'bottom', rtl: ar } },
        },
      });
    });
  }

  protected monthLabel(m: ReportMonth): string { return `${this.lang.pick(m.monthName, m.monthNameEn)} ${m.year}`; }

  protected pickDeal(target: { dealId: number | null; campaignId: number | null }, id: number | null): void {
    target.dealId = id;
    target.campaignId = null;
    this.planning.campaignOptions(id).subscribe((c) => (target === this.fu ? this.fuCampaigns : this.vlCampaigns).set(c));
  }

  protected runFollowUp(): void {
    this.fuError.set(null);
    this.fuLoading.set(true);
    this.http.get<FollowUpResult>('/api/reports/follow-up', { params: params(this.fu) })
      .pipe(finalize(() => this.fuLoading.set(false)))
      .subscribe({
        next: (r) => this.followUp.set(r),
        error: (e) => this.fuError.set(Object.values<string[]>(e?.error?.errors ?? {})[0]?.[0] ?? null),
      });
  }

  protected runLog(): void { this.vlApplied = { ...this.vl }; this.vlPage.set(0); this.loadLog(); }

  protected onPage(e: PageEvent): void { this.vlPage.set(e.pageIndex); this.loadLog(); }

  private loadLog(): void {
    this.vlLoading.set(true);
    this.planning.review({ ...this.vlApplied, statusId: VisitStatus.Completed, page: this.vlPage() + 1, pageSize: 20 })
      .pipe(finalize(() => this.vlLoading.set(false)))
      .subscribe((r) => { this.vlRows.set(r.items); this.vlTotal.set(r.total); this.vlRan.set(true); });
  }

  protected view(r: VisitReviewRow): void {
    this.planning.visit(r.visitId).subscribe((d) => this.dialog.open(VisitDetail, { data: d, direction: this.lang.dir(), maxWidth: '95vw' }));
  }

  protected exportLog(): void {
    const f = this.vlApplied;
    const name = (list: LookupItem[], id: number | null) => { const x = list.find((i) => i.id === id); return x ? this.lang.pick(x.name, x.nameEn) : null; };
    const title = [
      this.t.instant('reportsPage.visitLog'),
      [name(this.deals(), f.dealId), name(this.vlCampaigns(), f.campaignId)].filter(Boolean).join(' - '),
      f.dateFrom || f.dateTo ? `${f.dateFrom || '…'} → ${f.dateTo || '…'}` : '',
    ];
    this.exporting.set(true);
    this.http.post('/api/reports/visit-log/export', { filters: { ...f, dateFrom: f.dateFrom || null, dateTo: f.dateTo || null, statusId: VisitStatus.Completed }, title, arabic: this.lang.lang() === 'ar' },
      { responseType: 'blob' })
      .pipe(finalize(() => this.exporting.set(false)))
      .subscribe((b) => saveBlob(b, 'visits-log.xlsx'));
  }
}

function params(o: Record<string, unknown>): HttpParams {
  let p = new HttpParams();
  for (const [k, v] of Object.entries(o)) if (v !== null && v !== undefined && v !== '') p = p.set(k, String(v));
  return p;
}
