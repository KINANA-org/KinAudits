import { DatePipe, DecimalPipe } from '@angular/common';
import { Component, computed, effect, inject, input, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { saveBlob } from '../reports/download';
import {
  ClientPortalService, DashboardOptions, ExecutionCard, ExecutionOverview, NamedOption, PivotRequest, PivotResult, PortalContext, PortalReports,
} from './client-portal.service';

/**
 * The overview pivot (legacy ClientSite/dashboard.aspx and ExecutionOverview.aspx, RPT-020..039, RPT-049).
 * With an execution id the server limits the data to that execution's campaign.
 */
@Component({
  selector: 'ra-pivot-panel',
  imports: [FormsModule, DecimalPipe, TranslatePipe, MatFormFieldModule, MatSelectModule, MatInputModule, MatButtonModule, MatIconModule, MatProgressBarModule],
  template: `
    @let o = options();
    <section class="card filters">
      <div class="form-grid">
        <mat-form-field>
          <mat-label>{{ 'portal.report' | translate }}</mat-label>
          <mat-select [(ngModel)]="f.reportId">
            @for (id of o.reportIds; track id) { <mat-option [value]="id">{{ 'portal.reports.' + key(id) | translate }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'portal.location' | translate }}</mat-label>
          <mat-select [(ngModel)]="location">
            <mat-option value="All">{{ 'portal.allLocations' | translate }}</mat-option>
            <mat-option value="Cities">{{ 'portal.byCity' | translate }}</mat-option>
            @for (c of o.cities; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }} · {{ 'portal.byRegion' | translate }}</mat-option> }
          </mat-select>
        </mat-form-field>
        @if (f.reportId === reports.Availability) {
          <mat-form-field>
            <mat-label>{{ 'portal.category' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.categoryId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of o.categories; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'portal.serve' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.packUseId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              <mat-option [value]="1">{{ 'portal.singleServe' | translate }}</mat-option>
              <mat-option [value]="2">{{ 'portal.multiServe' | translate }}</mat-option>
            </mat-select>
          </mat-form-field>
        }
        @if (f.reportId === reports.Coolers) {
          <mat-form-field>
            <mat-label>{{ 'portal.doors' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.doors">
              @for (d of o.doors; track d.value) { <mat-option [value]="d.value">{{ 'portal.doorCount' | translate: { n: d.doors } }}</mat-option> }
            </mat-select>
          </mat-form-field>
        }
        @if (f.reportId !== reports.Availability && f.reportId !== reports.Coolers) {
          <mat-form-field>
            <mat-label>{{ 'portal.calculation' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.calculation">
              <mat-option value="Percentage">{{ 'portal.percentage' | translate }}</mat-option>
              <mat-option value="Number">{{ 'portal.numbers' | translate }}</mat-option>
            </mat-select>
          </mat-form-field>
        }
        <mat-form-field>
          <mat-label>{{ 'portal.from' | translate }}</mat-label>
          <input matInput type="date" [(ngModel)]="f.from" [max]="f.to" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'portal.to' | translate }}</mat-label>
          <input matInput type="date" [(ngModel)]="f.to" [min]="f.from" />
        </mat-form-field>
      </div>
      <div class="filter-actions">
        @if (error()) { <span class="error">{{ error() }}</span> }
        <button mat-stroked-button (click)="export()" [disabled]="!result()?.rows?.length || busy()"><mat-icon>download</mat-icon>{{ 'reportsPage.exportExcel' | translate }}</button>
        <button mat-flat-button (click)="run()" [disabled]="busy()"><mat-icon>search</mat-icon>{{ 'portal.show' | translate }}</button>
      </div>
    </section>

    @if (busy()) { <mat-progress-bar mode="indeterminate" /> }
    @if (result(); as r) {
      <section class="card table-card">
        <header class="grid-head">
          <h3>{{ shownTitle() }}</h3>
          <span class="muted">{{ 'portal.valueKind.' + r.valueKind | translate }}</span>
        </header>
        @if (r.rows.length) {
          <div class="table-scroll">
            <table class="pivot">
              <thead>
                <tr>
                  <th class="loc">{{ 'portal.locations' | translate }}</th>
                  @if (hasOutlets()) { <th class="num">{{ 'portal.outlets' | translate }}</th> }
                  @for (c of r.columns; track c.id) {
                    <th class="num">@for (l of (lang.lang() === 'ar' ? c.linesAr : c.lines); track $index) { <div [class.strong]="$last">{{ l }}</div> }</th>
                  }
                </tr>
              </thead>
              <tbody>
                @for (row of r.rows; track row.locationId) {
                  <tr>
                    <th class="loc">{{ lang.pick(row.locationName, row.locationNameEn) }}</th>
                    @if (hasOutlets()) { <td class="num">{{ row.outletCount ?? 0 | number }}</td> }
                    @for (c of r.columns; track c.id) {
                      @let v = row.values[c.id];
                      <td class="num" [class.na]="v === null || v === undefined" [style.background]="heat(v)">
                        @if (v === null || v === undefined) { NA } @else if (r.valueKind === 'percent') { {{ v | number: '1.0-0' }} % } @else { {{ v | number: '1.0-2' }} }
                      </td>
                    }
                  </tr>
                }
              </tbody>
            </table>
          </div>
        } @else {
          <p class="empty muted">{{ 'portal.noData' | translate }}</p>
        }
      </section>
    }
  `,
  styles: `
    .filters { margin-bottom: 16px; }
    .filter-actions { display: flex; justify-content: flex-end; align-items: center; gap: 8px; margin-top: 8px; }
    .error { color: var(--mat-sys-error); margin-inline-end: auto; }
    .table-card { padding: 0; overflow: hidden; }
    .grid-head { display: flex; justify-content: space-between; align-items: baseline; gap: 12px; padding: 12px 16px; flex-wrap: wrap; }
    .grid-head h3 { margin: 0; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 380px); }
    table.pivot { border-collapse: separate; border-spacing: 0; width: max-content; min-width: 100%; font-size: 13px; }
    .pivot th, .pivot td { padding: 8px 12px; border-bottom: 1px solid var(--mat-sys-outline-variant); }
    .pivot thead th { position: sticky; top: 0; background: var(--mat-sys-surface-container-high); z-index: 1; vertical-align: bottom; font-weight: 500; }
    .pivot thead th div { font-size: 11px; opacity: .75; white-space: nowrap; }
    .pivot thead th div.strong { font-size: 12px; opacity: 1; font-weight: 600; }
    .pivot .loc { position: sticky; inset-inline-start: 0; background: var(--mat-sys-surface-container); text-align: start; white-space: nowrap; z-index: 2; }
    .pivot thead .loc { z-index: 3; }
    .num { text-align: center; font-variant-numeric: tabular-nums; }
    .na { opacity: .45; }
    .empty { padding: 32px; text-align: center; }
  `,
})
export class PivotPanel {
  readonly options = input.required<DashboardOptions>();
  readonly executionId = input<number | null>(null);

  protected readonly lang = inject(LanguageService);
  private readonly api = inject(ClientPortalService);
  private readonly t = inject(TranslateService);
  protected readonly reports = PortalReports;

  protected f: PivotRequest = { reportId: PortalReports.Availability, location: 'Cities', calculation: 'Percentage' };
  /** 'All', 'Cities' or a city id (rows per region of that city). */
  protected location: 'All' | 'Cities' | number = 'Cities';
  protected readonly result = signal<PivotResult | null>(null);
  private readonly shown = signal<PivotRequest | null>(null);
  protected readonly busy = signal(false);
  protected readonly error = signal<string | null>(null);
  protected readonly hasOutlets = computed(() => this.result()?.rows.some((r) => r.outletCount !== null && r.outletCount !== undefined) ?? false);
  protected readonly shownTitle = computed(() => { const s = this.shown(); return s ? this.titleLines(s).slice(0, 2).join(' · ') : ''; });

  constructor() {
    // RPT-037: the first load runs the availability grid with the default dates.
    effect(() => {
      const o = this.options();
      untracked(() => {
        this.f = { ...this.f, from: o.defaultFrom, to: o.defaultTo, doors: o.doors[0]?.value ?? null };
        this.run();
      });
    });
  }

  protected key(id: number): string { return id < 0 ? 'm' + -id : 'r' + id; }

  private request(): PivotRequest {
    const loc = this.location;
    return {
      ...this.f,
      location: loc === 'All' || loc === 'Cities' ? loc : 'City',
      cityId: typeof loc === 'number' ? loc : null,
      categoryId: this.f.reportId === PortalReports.Availability ? this.f.categoryId : null,
      packUseId: this.f.reportId === PortalReports.Availability ? this.f.packUseId : null,
      from: this.f.from || null,
      to: this.f.to || null,
      executionId: this.executionId(),
    };
  }

  protected run(): void {
    const r = this.request();
    this.busy.set(true);
    this.error.set(null);
    this.api.pivot(r).pipe(finalize(() => this.busy.set(false))).subscribe({
      next: (p) => { this.result.set(p); this.shown.set(r); },
      error: (e) => this.error.set(Object.values<string[]>(e?.error?.errors ?? {})[0]?.[0] ?? this.t.instant('errors.unexpected')),
    });
  }

  protected export(): void {
    const r = this.shown();
    if (!r) return;
    this.busy.set(true);
    this.api.export(r, this.titleLines(r), this.lang.lang() === 'ar')
      .pipe(finalize(() => this.busy.set(false)))
      .subscribe((b) => saveBlob(b, 'overview.xlsx'));
  }

  /** RPT-038: report, location, filters and dates as the export's title lines. */
  private titleLines(r: PivotRequest): string[] {
    const o = this.options();
    const pick = (list: NamedOption[], id?: number | null) => { const x = list.find((i) => i.id === id); return x ? this.lang.pick(x.name, x.nameEn) : null; };
    const location = r.location === 'All' ? this.t.instant('portal.allLocations')
      : r.location === 'Cities' ? this.t.instant('portal.byCity') : pick(o.cities, r.cityId);
    const extra = [
      r.categoryId ? pick(o.categories, r.categoryId) : null,
      r.packUseId ? this.t.instant(r.packUseId === 1 ? 'portal.singleServe' : 'portal.multiServe') : null,
      r.reportId === PortalReports.Coolers && r.doors ? this.t.instant('portal.doorCount', { n: o.doors.find((d) => d.value === r.doors)?.doors }) : null,
    ].filter(Boolean).join(' - ');
    return [this.t.instant('portal.reports.' + this.key(r.reportId)), location ?? '', extra, `${r.from ?? '…'} → ${r.to ?? '…'}`];
  }

  /** A light tint for percentages so high and low cells stand out; numbers stay plain. */
  protected heat(v: number | null | undefined): string | null {
    if (v === null || v === undefined || this.result()?.valueKind !== 'percent') return null;
    const a = Math.max(0, Math.min(100, v)) / 100;
    return `color-mix(in srgb, #2e7d32 ${Math.round(a * 28)}%, transparent)`;
  }
}

/** Client overview (legacy ClientSite/dashboard.aspx). */
@Component({
  selector: 'ra-client-overview',
  imports: [TranslatePipe, MatProgressBarModule, PivotPanel],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.clientDashboard' | translate }}</h1>
          <p class="muted">{{ scopeText() }}</p>
        </div>
      </header>
      @if (options(); as o) { <ra-pivot-panel [options]="o" /> } @else { <mat-progress-bar mode="indeterminate" /> }
    </div>
  `,
})
export class ClientOverview {
  private readonly api = inject(ClientPortalService);
  private readonly lang = inject(LanguageService);
  private readonly t = inject(TranslateService);
  protected readonly options = signal<DashboardOptions | null>(null);
  private readonly context = signal<PortalContext | null>(null);
  protected readonly scopeText = computed(() => {
    const c = this.context();
    this.lang.lang();
    if (!c) return '';
    return c.isAdmin ? this.t.instant('portal.adminScope') : this.t.instant('portal.customerScope', { name: this.lang.pick(c.customerName, c.customerNameEn) });
  });

  constructor() {
    this.api.context().subscribe((c) => this.context.set(c));
    this.api.options().subscribe((o) => this.options.set(o));
  }
}

/** Ready-made reports: completed executions as cards (legacy ClientSite/ReadyMade.aspx, RPT-040..047). */
@Component({
  selector: 'ra-ready-made',
  imports: [FormsModule, DatePipe, DecimalPipe, TranslatePipe, RouterLink, MatFormFieldModule, MatSelectModule, MatIconModule, MatProgressBarModule],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'portal.readyMade' | translate }}</h1>
          <p class="muted">{{ 'portal.readyMadeHint' | translate }}</p>
        </div>
        <mat-form-field class="deal">
          <mat-label>{{ 'planning.deal' | translate }}</mat-label>
          <mat-select [ngModel]="dealId()" (ngModelChange)="dealId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (d of deals(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
      </header>

      @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
      <section class="cards">
        @for (c of cards(); track c.executionId) {
          <a class="card exec" [routerLink]="['/client/executions', c.executionId]">
            <div class="top">
              <span class="mode">{{ 'portal.mode.' + c.mode | translate }}</span>
              <mat-icon>chevron_{{ lang.dir() === 'rtl' ? 'left' : 'right' }}</mat-icon>
            </div>
            <h3>{{ lang.pick(c.campaignName, c.campaignNameEn) }}</h3>
            <p class="window">{{ lang.pick(c.title, c.titleEn) }}</p>
            <div class="counters">
              <div><b>{{ c.cities | number }}</b><span>{{ 'portal.cities' | translate }}</span></div>
              <div><b>{{ c.regions | number }}</b><span>{{ 'portal.regions' | translate }}</span></div>
              <div><b>{{ c.districts | number }}</b><span>{{ 'portal.districts' | translate }}</span></div>
              <div><b>{{ c.outlets | number }}</b><span>{{ 'portal.outlets' | translate }}</span></div>
            </div>
            <div class="foot muted">
              <span><mat-icon inline>description</mat-icon> {{ 'portal.reportCount' | translate: { n: c.reports } }}</span>
              @if (c.generatedAt) { <span><mat-icon inline>schedule</mat-icon> {{ c.generatedAt | date: 'dd/MM/yyyy HH:mm' }}</span> }
            </div>
          </a>
        } @empty {
          @if (!loading()) { <div class="card empty muted">{{ 'portal.noExecutions' | translate }}</div> }
        }
      </section>
    </div>
  `,
  styles: `
    .deal { min-width: 240px; }
    .cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(300px, 1fr)); gap: 16px; }
    .exec { display: flex; flex-direction: column; gap: 6px; color: inherit; text-decoration: none; transition: box-shadow .15s, transform .15s; }
    .exec:hover { box-shadow: var(--mat-sys-level3); transform: translateY(-2px); }
    .top { display: flex; justify-content: space-between; align-items: center; }
    .mode { font-size: 12px; padding: 2px 10px; border-radius: 12px; background: var(--mat-sys-primary-container); color: var(--mat-sys-on-primary-container); }
    h3 { margin: 4px 0 0; }
    .window { margin: 0; opacity: .8; }
    .counters { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin: 10px 0 4px; text-align: center; }
    .counters div { display: flex; flex-direction: column; padding: 8px 0; border-radius: 8px; background: var(--mat-sys-surface-container-high); }
    .counters b { font-size: 1.2rem; }
    .counters span { font-size: 11px; opacity: .75; }
    .foot { display: flex; justify-content: space-between; gap: 8px; font-size: 12px; flex-wrap: wrap; }
    .empty { text-align: center; padding: 40px; grid-column: 1 / -1; }
  `,
})
export class ReadyMade {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(ClientPortalService);
  protected readonly deals = signal<NamedOption[]>([]);
  protected readonly dealId = signal<number | null>(null);
  protected readonly cards = signal<ExecutionCard[]>([]);
  protected readonly loading = signal(false);

  constructor() {
    this.api.deals().subscribe((d) => this.deals.set(d));
    effect(() => {
      const deal = this.dealId();
      untracked(() => {
        this.loading.set(true);
        this.api.executions(deal).pipe(finalize(() => this.loading.set(false))).subscribe((c) => this.cards.set(c));
      });
    });
  }
}

/** One execution: its counters and the overview pivot limited to its campaign (legacy ExecutionOverview.aspx, RPT-048..052). */
@Component({
  selector: 'ra-execution-view',
  imports: [DatePipe, DecimalPipe, TranslatePipe, RouterLink, MatButtonModule, MatIconModule, MatProgressBarModule, PivotPanel],
  template: `
    <div class="page">
      @if (data(); as d) {
        @let c = d.execution;
        <header class="page-header">
          <div>
            <a mat-button routerLink="/client/executions" class="back"><mat-icon>{{ lang.dir() === 'rtl' ? 'arrow_forward' : 'arrow_back' }}</mat-icon>{{ 'portal.readyMade' | translate }}</a>
            <h1>{{ lang.pick(c.campaignName, c.campaignNameEn) }}</h1>
            <p class="muted">{{ 'portal.mode.' + c.mode | translate }} · {{ c.start | date: 'dd/MM/yyyy' }} – {{ c.end | date: 'dd/MM/yyyy' }}</p>
          </div>
        </header>
        <section class="strip">
          <div class="card"><b>{{ c.cities | number }}</b><span>{{ 'portal.cities' | translate }}</span></div>
          <div class="card"><b>{{ c.regions | number }}</b><span>{{ 'portal.regions' | translate }}</span></div>
          <div class="card"><b>{{ c.districts | number }}</b><span>{{ 'portal.districts' | translate }}</span></div>
          <div class="card"><b>{{ c.outlets | number }}</b><span>{{ 'portal.outlets' | translate }}</span></div>
          <div class="card"><b>{{ c.reports | number }}</b><span>{{ 'portal.reportFiles' | translate }}</span></div>
        </section>
        <p class="muted note"><mat-icon inline>info</mat-icon> {{ 'portal.filesLater' | translate }}</p>
        <ra-pivot-panel [options]="d.options" [executionId]="c.executionId" />
      } @else if (missing()) {
        <div class="card empty muted">{{ 'portal.executionMissing' | translate }}</div>
      } @else {
        <mat-progress-bar mode="indeterminate" />
      }
    </div>
  `,
  styles: `
    .back { margin-inline-start: -12px; }
    h1 { margin: 4px 0 0; }
    .strip { display: grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap: 12px; margin: 8px 0 12px; }
    .strip .card { display: flex; flex-direction: column; align-items: center; padding: 12px; }
    .strip b { font-size: 1.4rem; }
    .strip span { font-size: 12px; opacity: .75; }
    .note { margin: 0 0 12px; }
    .empty { text-align: center; padding: 40px; }
  `,
})
export class ExecutionView {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(ClientPortalService);
  protected readonly data = signal<ExecutionOverview | null>(null);
  protected readonly missing = signal(false);

  constructor() {
    const id = Number(inject(ActivatedRoute).snapshot.paramMap.get('id'));
    this.api.execution(id).subscribe({ next: (d) => this.data.set(d), error: () => this.missing.set(true) });
  }
}
