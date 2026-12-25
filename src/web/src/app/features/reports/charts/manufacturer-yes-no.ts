import { DecimalPipe, PercentPipe } from '@angular/common';
import { HttpClient } from '@angular/common/http';
import { Component, computed, inject, signal, viewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatMenuModule } from '@angular/material/menu';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatTooltipModule } from '@angular/material/tooltip';
import { RouterLink } from '@angular/router';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import {
  BarSeriesService, CategoryService, ChartComponent, ChartModule, ExportService, LegendService, LineSeriesService, TooltipService,
} from '@syncfusion/ej2-angular-charts';
import { ExcelExportService, GridComponent, GridModule, SortService } from '@syncfusion/ej2-angular-grids';
import { finalize, firstValueFrom } from 'rxjs';
import { LanguageService } from '../../../core/i18n/language.service';
import { LookupItem, MasterService } from '../../master/master.service';
import { prepareSyncfusion } from './syncfusion';

interface ChartCampaign { id: number; name: string; nameEn?: string; dealName: string; dealNameEn?: string }
interface ReportMonth { scheduleId: number; year: number; month: number; monthName: string; monthNameEn: string }
interface YesNoQuestion extends LookupItem { manufacturerIds: number[] }
interface Options { questions: YesNoQuestion[]; manufacturers: LookupItem[]; months: ReportMonth[] }
interface ChartMonth extends ReportMonth { visits: number }
interface ChartCell { scheduleId: number; manufacturerId: number; visits: number }
interface ChartData { question: string; questionEn?: string; months: ChartMonth[]; manufacturers: LookupItem[]; cells: ChartCell[] }
interface Point { x: string; y: number; tip: string }
interface Series { key: string; name: string; fill: string; points: Point[] }

/** Validated categorical palette (dataviz reference palette), fixed slot order; dark steps are selected, not flipped. */
const PALETTE = {
  light: ['#257de0', '#f47230', '#00b894', '#f2a600', '#ee7fac', '#008a17', '#6a4ce2', '#ec4647'],
  dark: ['#338ced', '#e76624', '#00a888', '#d28e05', '#e24d8b', '#0aac23', '#9887ef', '#eb6263'],
};
const INK = { light: { text: '#44474e', grid: '#e1e2ec' }, dark: { text: '#c4c6d0', grid: '#44474e' } };
/** More months than this and the bar view shows the range total per manufacturer instead of one bar per month. */
const MAX_BAR_MONTHS = 4;
const MAX_LINES = PALETTE.light.length;
const CHAIN_ANY = -88, CHAIN_NONE = -77;

/**
 * Manufacturer yes/no chart (pilot of the Angular survey charts). Replaces Manufacturers_YesNo_Chart.rdl: the share of a
 * campaign's completed visits in which each manufacturer got the chosen answer to a yes/no question, per month (RPT-114).
 * Numbers come from /api/reports/charts (parity-tested against rpt_Manufacture_YesNo_Chart); Syncfusion draws them.
 */
@Component({
  selector: 'ra-manufacturer-yes-no',
  imports: [
    FormsModule, DecimalPipe, PercentPipe, RouterLink, TranslatePipe, MatFormFieldModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatMenuModule, MatProgressBarModule, MatTooltipModule, ChartModule, GridModule,
  ],
  providers: [
    BarSeriesService, LineSeriesService, CategoryService, LegendService, TooltipService, ExportService, ExcelExportService, SortService,
  ],
  template: `
    <div class="page ra-sf">
      <header class="page-header">
        <h1>{{ 'chartManufacturerYesNo.title' | translate }}</h1>
        @if (data()) {
          <a mat-stroked-button [routerLink]="'/reports/viewer'" [queryParams]="legacyParams()">
            <mat-icon>history</mat-icon>{{ 'chartManufacturerYesNo.openLegacy' | translate }}
          </a>
        }
        <p class="subtitle">{{ 'chartManufacturerYesNo.subtitle' | translate }}</p>
      </header>

      <section class="card">
        <div class="form-grid">
          <mat-form-field>
            <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
            <mat-select [ngModel]="campaignId()" (ngModelChange)="pickCampaign($event)">
              @for (c of campaigns(); track c.id) {
                <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }} · {{ lang.pick(c.dealName, c.dealNameEn) }}</mat-option>
              }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.question' | translate }}</mat-label>
            <mat-select [ngModel]="f.questionId" (ngModelChange)="pickQuestion($event)" [disabled]="!options()?.questions?.length">
              @for (q of options()?.questions ?? []; track q.id) { <mat-option [value]="q.id">{{ lang.pick(q.name, q.nameEn) }}</mat-option> }
            </mat-select>
            @if (options() && !options()!.questions.length) { <mat-hint>{{ 'chartManufacturerYesNo.noQuestions' | translate }}</mat-hint> }
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.answer' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.yes">
              <mat-option [value]="true">{{ 'chartManufacturerYesNo.yes' | translate }}</mat-option>
              <mat-option [value]="false">{{ 'chartManufacturerYesNo.no' | translate }}</mat-option>
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'reportsPage.fromMonth' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.fromScheduleId">
              @for (m of options()?.months ?? []; track m.scheduleId) { <mat-option [value]="m.scheduleId">{{ monthLabel(m) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'reportsPage.toMonth' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.toScheduleId">
              @for (m of options()?.months ?? []; track m.scheduleId) { <mat-option [value]="m.scheduleId">{{ monthLabel(m) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.manufacturers' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.manufacturerIds" multiple [placeholder]="'chartManufacturerYesNo.allManufacturers' | translate">
              @for (m of manufacturersFor(f.questionId); track m.id) { <mat-option [value]="m.id">{{ lang.pick(m.name, m.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.city' | translate }}</mat-label>
            <mat-select [ngModel]="f.cityId" (ngModelChange)="pickCity($event)">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of cities(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.region' | translate }}</mat-label>
            <mat-select [ngModel]="f.regionId" (ngModelChange)="pickRegion($event)" [disabled]="!f.cityId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (r of regions(); track r.id) { <mat-option [value]="r.id">{{ lang.pick(r.name, r.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.district' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.districtId" [disabled]="!f.regionId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (d of districts(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.chain' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.chainId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              <mat-option [value]="chainAny">{{ 'chartManufacturerYesNo.anyChain' | translate }}</mat-option>
              <mat-option [value]="chainNone">{{ 'chartManufacturerYesNo.noChain' | translate }}</mat-option>
              @for (c of chains(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.outletType' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.outletTypeId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (t of outletTypes(); track t.id) { <mat-option [value]="t.id">{{ lang.pick(t.name, t.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <div class="actions">
            <button mat-flat-button (click)="run()" [disabled]="!canRun() || loading()">
              <mat-icon>bar_chart</mat-icon>{{ 'chartManufacturerYesNo.show' | translate }}
            </button>
          </div>
        </div>
        @if (error()) { <p class="error">{{ error() }}</p> }
        @if (!campaignId() && campaigns().length) { <p class="muted">{{ 'chartManufacturerYesNo.pickCampaign' | translate }}</p> }
      </section>

      @if (loading()) { <mat-progress-bar mode="indeterminate" /> }

      @if (data(); as d) {
        @if (!d.months.length) {
          <section class="card empty muted">{{ 'chartManufacturerYesNo.noData' | translate }}</section>
        } @else {
          <section class="tiles">
            <div class="card tile">
              <span class="tile-label">{{ 'chartManufacturerYesNo.completedVisits' | translate }}</span>
              <span class="tile-value">{{ totalVisits() | number }}</span>
            </div>
            <div class="card tile">
              <span class="tile-label">{{ 'chartManufacturerYesNo.months' | translate }}</span>
              <span class="tile-value">{{ d.months.length }}</span>
              <span class="tile-note">{{ monthLabel(d.months[0]) }} – {{ monthLabel(d.months[d.months.length - 1]) }}</span>
            </div>
            @if (leader(); as l) {
              <div class="card tile">
                <span class="tile-label">{{ 'chartManufacturerYesNo.highestShare' | translate }}</span>
                <span class="tile-value">{{ l.share | percent: '1.0-1' }}</span>
                <span class="tile-note">{{ l.name }} · {{ l.yes | number }} / {{ totalVisits() | number }}</span>
              </div>
            }
          </section>

          <section class="card chart-card">
            <div class="toolbar">
              <h2>{{ lang.pick(d.question, d.questionEn) }} = {{ (applied().yes ? 'chartManufacturerYesNo.yes' : 'chartManufacturerYesNo.no') | translate }}</h2>
              <mat-button-toggle-group [ngModel]="view()" (ngModelChange)="view.set($event)" hideSingleSelectionIndicator>
                <mat-button-toggle value="bar"><mat-icon>align_horizontal_left</mat-icon>{{ 'chartManufacturerYesNo.byManufacturer' | translate }}</mat-button-toggle>
                <mat-button-toggle value="trend"><mat-icon>show_chart</mat-icon>{{ 'chartManufacturerYesNo.trend' | translate }}</mat-button-toggle>
              </mat-button-toggle-group>
              <mat-button-toggle-group [ngModel]="percent()" (ngModelChange)="percent.set($event)" hideSingleSelectionIndicator>
                <mat-button-toggle [value]="true">{{ 'chartManufacturerYesNo.percent' | translate }}</mat-button-toggle>
                <mat-button-toggle [value]="false">{{ 'chartManufacturerYesNo.count' | translate }}</mat-button-toggle>
              </mat-button-toggle-group>
              <button mat-icon-button [matMenuTriggerFor]="exportMenu" [matTooltip]="'chartManufacturerYesNo.download' | translate">
                <mat-icon>download</mat-icon>
              </button>
              <mat-menu #exportMenu="matMenu">
                <button mat-menu-item (click)="exportChart('PNG')"><mat-icon>image</mat-icon>{{ 'chartManufacturerYesNo.downloadPng' | translate }}</button>
                <button mat-menu-item (click)="exportChart('SVG')"><mat-icon>polyline</mat-icon>{{ 'chartManufacturerYesNo.downloadSvg' | translate }}</button>
              </mat-menu>
            </div>
            @if (trendCapped()) { <p class="muted note">{{ 'chartManufacturerYesNo.topShown' | translate: { n: maxLines } }}</p> }
            <!-- The box keeps the chart's height while a toggle re-creates it, so the page does not jump. -->
            <div [style.min-height]="chartHeight()">
            @if (ready()) {
              @for (k of [chartKey()]; track k) {
                <ejs-chart #chart [height]="chartHeight()" width="100%" background="transparent" [theme]="lang.dark() ? 'Material3Dark' : 'Material3'"
                  [enableRtl]="lang.dir() === 'rtl'" [border]="{ width: 0 }" [margin]="{ left: 16, right: 28, top: 8, bottom: 8 }" [chartArea]="{ border: { width: 0 } }"
                  [primaryXAxis]="xAxis()" [primaryYAxis]="yAxis()" [legendSettings]="legend()" [tooltip]="tooltip()" [enableAnimation]="true">
                  <e-series-collection>
                    @for (s of series(); track s.key) {
                      @if (view() === 'bar') {
                        <e-series type="Bar" [dataSource]="s.points" xName="x" yName="y" tooltipMappingName="tip" [name]="s.name" [fill]="s.fill"
                          [columnWidth]="0.78" [columnSpacing]="0.15" [cornerRadius]="barRadius()" />
                      } @else {
                        <e-series type="Line" [dataSource]="s.points" xName="x" yName="y" tooltipMappingName="tip" [name]="s.name" [fill]="s.fill" [width]="2"
                          [marker]="{ visible: true, width: 8, height: 8, isFilled: true }" />
                      }
                    }
                  </e-series-collection>
                </ejs-chart>
              }
            }
            </div>
          </section>

          <section class="card">
            <div class="toolbar">
              <h2>{{ 'chartManufacturerYesNo.table' | translate }}</h2>
              <button mat-stroked-button (click)="exportExcel()"><mat-icon>table_view</mat-icon>{{ 'chartManufacturerYesNo.exportExcel' | translate }}</button>
            </div>
            <div [style.min-height.px]="gridHeader + rows().length * gridRow">
            @if (ready()) {
              @for (k of [gridKey()]; track k) {
                <ejs-grid #grid [dataSource]="rows()" [columns]="columns()" [allowSorting]="true" [allowExcelExport]="true"
                  [enableRtl]="lang.dir() === 'rtl'" gridLines="Horizontal" [rowHeight]="gridRow" />
              }
            }
            </div>
          </section>
        }
      }
    </div>
  `,
  styles: `
    .card { margin-bottom: var(--ra-gap); }
    .actions { display: flex; align-items: flex-start; padding-top: 6px; }
    .error { color: var(--mat-sys-error); margin: 0; }
    .empty { text-align: center; padding: 40px; }
    .tiles { display: grid; gap: var(--ra-gap); grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); }
    .tile { display: flex; flex-direction: column; gap: 2px; }
    .tile-label { font: var(--mat-sys-label-large); color: var(--mat-sys-on-surface-variant); }
    .tile-value { font: var(--mat-sys-display-small); line-height: 1.1; }
    .tile-note { font: var(--mat-sys-body-small); color: var(--mat-sys-on-surface-variant); }
    .toolbar { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; margin-bottom: 12px;
      h2 { font: var(--mat-sys-title-medium); margin: 0; flex: 1; min-width: 200px; } }
    .note { margin: 0 0 8px; font: var(--mat-sys-body-small); }
    mat-button-toggle-group { --mat-button-toggle-height: 36px; }
    mat-button-toggle mat-icon { margin-inline-end: 6px; vertical-align: middle; font-size: 20px; width: 20px; height: 20px; }
  `,
})
export class ManufacturerYesNoChart {
  protected readonly lang = inject(LanguageService);
  private readonly http = inject(HttpClient);
  private readonly master = inject(MasterService);
  private readonly t = inject(TranslateService);

  protected readonly chainAny = CHAIN_ANY;
  protected readonly chainNone = CHAIN_NONE;
  protected readonly maxLines = MAX_LINES;
  protected readonly gridHeader = 46;
  protected readonly gridRow = 44;

  protected readonly ready = signal(false);
  protected readonly campaigns = signal<ChartCampaign[]>([]);
  protected readonly campaignId = signal<number | null>(null);
  protected readonly options = signal<Options | null>(null);
  protected readonly cities = signal<LookupItem[]>([]);
  protected readonly regions = signal<LookupItem[]>([]);
  protected readonly districts = signal<LookupItem[]>([]);
  protected readonly chains = signal<LookupItem[]>([]);
  protected readonly outletTypes = signal<LookupItem[]>([]);
  protected readonly loading = signal(false);
  protected readonly error = signal<string | null>(null);
  protected readonly data = signal<ChartData | null>(null);
  /** Counts the results shown, so each new result gets a freshly built chart and grid. */
  private readonly runs = signal(0);
  /** The campaign's manufacturers in their configured order when the shown result was run: their colour slots. */
  private entityOrder = new Map<number, number>();
  protected readonly view = signal<'bar' | 'trend'>('bar');
  protected readonly percent = signal(true);

  /** The filters being edited; `applied` is what the shown data was asked with. */
  protected f = this.emptyFilters();
  protected readonly applied = signal(this.emptyFilters());

  private readonly chart = viewChild<ChartComponent>('chart');
  private readonly grid = viewChild<GridComponent>('grid');

  protected readonly totalVisits = computed(() => this.data()?.months.reduce((s, m) => s + m.visits, 0) ?? 0);

  /** Yes visits and share per manufacturer over the whole range, in the API's order (largest first). */
  private readonly totals = computed(() => {
    const d = this.data();
    if (!d) return [];
    const all = this.totalVisits();
    return d.manufacturers.map((m) => {
      const yes = d.cells.filter((c) => c.manufacturerId === m.id).reduce((s, c) => s + c.visits, 0);
      return { id: m.id, name: this.lang.pick(m.name, m.nameEn), yes, share: all ? yes / all : 0 };
    });
  });

  protected readonly leader = computed(() => this.totals()[0] ?? null);

  /** Line view: at most MAX_LINES manufacturers, so colours are never cycled. */
  protected readonly trendCapped = computed(() => this.view() === 'trend' && this.totals().length > MAX_LINES);

  protected readonly series = computed<Series[]>(() => {
    const d = this.data();
    if (!d) return [];
    const pct = this.percent();
    const cell = (sid: number, mid: number) => d.cells.find((c) => c.scheduleId === sid && c.manufacturerId === mid)?.visits ?? 0;
    const point = (x: string, yes: number, total: number): Point => {
      const value = pct ? (total ? yes / total : 0) : yes;
      const shown = pct ? `${((total ? yes / total : 0) * 100).toFixed(1)}%` : `${yes}`;
      return { x, y: value, tip: this.t.instant('chartManufacturerYesNo.tooltip', { value: shown, yes, total }) };
    };
    const palette = this.palette();
    if (this.view() === 'bar') {
      if (d.months.length > MAX_BAR_MONTHS) {
        // Many months: one bar per manufacturer for the whole range (switch to the trend view for month by month).
        const range = `${this.monthLabel(d.months[0])} – ${this.monthLabel(d.months[d.months.length - 1])}`;
        return [{ key: 'total', name: range, fill: palette[0], points: this.totals().map((m) => point(m.name, m.yes, this.totalVisits())) }];
      }
      return d.months.map((mo, i) => ({
        key: `m${mo.scheduleId}`,
        name: this.monthLabel(mo),
        fill: palette[i],
        points: this.totals().map((m) => point(m.name, cell(mo.scheduleId, m.id), mo.visits)),
      }));
    }
    // Trend: one line per manufacturer. Each keeps its campaign colour slot, so filtering never repaints the others;
    // a campaign with more manufacturers than colours falls back to slots by position among the lines shown.
    const order = this.entityOrder;
    const pinned = order.size <= palette.length;
    return this.totals().slice(0, MAX_LINES)
      .sort((a, b) => (order.get(a.id) ?? 999) - (order.get(b.id) ?? 999))
      .map((m, i) => ({
        key: `p${m.id}`,
        name: m.name,
        fill: palette[pinned ? (order.get(m.id) ?? i) : i],
        points: d.months.map((mo) => point(this.monthLabel(mo), cell(mo.scheduleId, m.id), mo.visits)),
      }));
  });

  protected readonly palette = computed(() => (this.lang.dark() ? PALETTE.dark : PALETTE.light));

  /** Changing the view, mode, theme, language or data re-creates the chart (and the grid, minus the view) with fresh settings. */
  protected readonly gridKey = computed(() => [this.percent(), this.lang.dark(), this.lang.lang(), this.runs()].join('|'));
  protected readonly chartKey = computed(() => [this.view(), this.gridKey(), this.series().map((s) => s.key).join()].join('|'));

  protected readonly chartHeight = computed(() => {
    if (this.view() === 'trend') return '420px';
    const bars = this.series().length;
    return `${Math.max(320, this.totals().length * (bars * 16 + 20) + 110)}px`;
  });

  protected readonly barRadius = computed(() =>
    this.lang.dir() === 'rtl' ? { topLeft: 4, bottomLeft: 4 } : { topRight: 4, bottomRight: 4 });

  private readonly ink = computed(() => (this.lang.dark() ? INK.dark : INK.light));
  private readonly font = { fontFamily: 'Cairo Variable, sans-serif', size: '13px' };

  protected readonly xAxis = computed(() => ({
    valueType: 'Category',
    isInversed: this.view() === 'bar',
    labelIntersectAction: 'Trim',
    maximumLabelWidth: 180,
    majorGridLines: { width: 0 },
    majorTickLines: { width: 0 },
    lineStyle: { width: this.view() === 'bar' ? 0 : 1, color: this.ink().grid },
    labelStyle: { ...this.font, color: this.ink().text },
  }));

  protected readonly yAxis = computed(() => ({
    minimum: 0,
    maximum: this.percent() ? 1 : null,
    interval: this.percent() ? 0.2 : null,
    labelFormat: this.percent() ? 'p0' : 'n0',
    title: this.percent()
      ? this.t.instant('chartManufacturerYesNo.shareAxis')
      : this.t.instant('chartManufacturerYesNo.countAxis', { answer: this.t.instant(this.applied().yes ? 'chartManufacturerYesNo.yes' : 'chartManufacturerYesNo.no') }),
    titleStyle: { ...this.font, color: this.ink().text },
    majorGridLines: { width: 1, color: this.ink().grid },
    majorTickLines: { width: 0 },
    lineStyle: { width: 0 },
    labelStyle: { ...this.font, color: this.ink().text },
  }));

  protected readonly legend = computed(() => ({
    visible: this.series().length > 1,
    position: 'Top',
    // Syncfusion keeps 'Near' on the left even with enableRtl; start the legend where the reader starts.
    alignment: this.lang.dir() === 'rtl' ? 'Far' : 'Near',
    shapeHeight: 10,
    shapeWidth: 10,
    textStyle: { ...this.font, color: this.ink().text },
  }));

  protected readonly tooltip = computed(() => ({
    enable: true,
    header: '${point.x}',
    format: '${series.name}: <b>${point.tooltip}</b>',
    textStyle: { fontFamily: this.font.fontFamily },
  }));

  /** Table view: one row per manufacturer, a column per month (header carries that month's completed visits), and the total. */
  protected readonly columns = computed(() => {
    const d = this.data();
    if (!d) return [];
    const format = this.percent() ? 'P1' : 'N0';
    return [
      { field: 'name', headerText: this.t.instant('chartManufacturerYesNo.manufacturer'), width: 220, textAlign: 'Left' },
      ...d.months.map((m) => ({
        field: `m${m.scheduleId}`, format, textAlign: 'Right', width: 170,
        headerText: `${this.monthLabel(m)} · ${this.t.instant('chartManufacturerYesNo.visitsHeader', { n: m.visits.toLocaleString('en-US') })}`,
      })),
      {
        field: 'total', format, textAlign: 'Right', width: 170,
        headerText: `${this.t.instant('chartManufacturerYesNo.total')} · ${this.t.instant('chartManufacturerYesNo.visitsHeader', { n: this.totalVisits().toLocaleString('en-US') })}`,
      },
    ];
  });

  protected readonly rows = computed(() => {
    const d = this.data();
    if (!d) return [];
    const pct = this.percent();
    return this.totals().map((m) => {
      const row: Record<string, string | number> = { name: m.name, total: pct ? m.share : m.yes };
      for (const mo of d.months) {
        const yes = d.cells.find((c) => c.scheduleId === mo.scheduleId && c.manufacturerId === m.id)?.visits ?? 0;
        row[`m${mo.scheduleId}`] = pct ? (mo.visits ? yes / mo.visits : 0) : yes;
      }
      return row;
    });
  });

  /** The same filters in the old Bold report (Manufacturers_YesNo_Chart.rdl), to compare during the pilot. */
  protected readonly legacyParams = computed(() => {
    const d = this.data();
    const a = this.applied();
    const months = this.options()?.months ?? [];
    const month = (id: number | null) => months.find((m) => m.scheduleId === id);
    const name = (m?: ReportMonth) => (m ? `${m.monthNameEn} ${m.year}` : '');
    // The legacy report prints these names in its header (English, as the old report did).
    const label = (items: LookupItem[], id: number | null) => {
      const item = id == null ? undefined : items.find((i) => i.id === id);
      return item ? item.nameEn || item.name : 'All';
    };
    return {
      report: 'Manufacturers_YesNo_Chart',
      'p.campaignId': a.campaignId, 'p.questionId': a.questionId, 'p.answer': a.yes ? 'نعم' : 'لا',
      'p.manufacturerId': a.manufacturerIds.length ? a.manufacturerIds.join(',') : -99,
      'p.fromScheduleId': a.fromScheduleId, 'p.toScheduleId': a.toScheduleId, 'p.fromPeriodId': -99, 'p.toPeriodId': -99,
      'p.startDate': '2000-01-01', 'p.endDate': '2100-01-01',
      'p.cityId': a.cityId ?? -99, 'p.regionId': a.regionId ?? -99, 'p.districtId': a.districtId ?? -99,
      'p.chainId': a.chainId ?? -99, 'p.outletTypeId': a.outletTypeId ?? -99, 'p.outletId': -99,
      'p.presentationFormId': this.view() === 'bar' ? 2 : 1, 'p.calculationMethodId': this.percent() ? 1 : 2,
      'p.questionName': d?.questionEn ?? d?.question ?? '',
      'p.manufacturerName': a.manufacturerIds.length
        ? (this.options()?.manufacturers ?? []).filter((m) => a.manufacturerIds.includes(m.id)).map((m) => m.nameEn || m.name).join(', ') : 'All',
      'p.fromScheduleName': name(month(a.fromScheduleId)), 'p.toScheduleName': name(month(a.toScheduleId)),
      'p.cityName': label(this.cities(), a.cityId), 'p.regionName': label(this.regions(), a.regionId),
      'p.districtName': label(this.districts(), a.districtId), 'p.outletTypeName': label(this.outletTypes(), a.outletTypeId),
      'p.chainName': a.chainId === CHAIN_ANY ? 'Any chain' : a.chainId === CHAIN_NONE ? 'No chain' : label(this.chains(), a.chainId),
    };
  });

  constructor() {
    prepareSyncfusion(() => firstValueFrom(this.http.get<{ key: string }>('/api/reports/charts/license')).then((r) => r.key))
      .then(() => this.ready.set(true));
    this.master.lookup('cities', null, true).subscribe((d) => this.cities.set(d));
    this.master.lookup('chains', null, true).subscribe((d) => this.chains.set(d));
    this.master.lookup('outlet-types', null, true).subscribe((d) => this.outletTypes.set(d));
    this.http.get<ChartCampaign[]>('/api/reports/charts/campaigns').subscribe((c) => {
      this.campaigns.set(c);
      if (c.length) this.pickCampaign(c[0].id, true);
    });
  }

  protected monthLabel(m: ReportMonth): string {
    return `${this.lang.pick(m.monthName, m.monthNameEn)} ${m.year}`;
  }

  /** The campaign manufacturers the question is asked about, in the campaign's order. */
  protected manufacturersFor(questionId: number | null): LookupItem[] {
    const o = this.options();
    const ids = new Set(o?.questions.find((q) => q.id === questionId)?.manufacturerIds ?? []);
    return (o?.manufacturers ?? []).filter((m) => ids.has(m.id));
  }

  protected pickQuestion(id: number | null): void {
    const asked = new Set(this.manufacturersFor(id).map((m) => m.id));
    this.f = { ...this.f, questionId: id, manufacturerIds: this.f.manufacturerIds.filter((m) => asked.has(m)) };
  }

  protected canRun(): boolean {
    return !!(this.f.campaignId && this.f.questionId && this.f.fromScheduleId && this.f.toScheduleId);
  }

  protected pickCampaign(id: number, runAfter = false): void {
    this.campaignId.set(id);
    this.options.set(null);
    this.f = { ...this.f, campaignId: id, questionId: null, manufacturerIds: [], fromScheduleId: null, toScheduleId: null };
    this.http.get<Options>('/api/reports/charts/manufacturer-yes-no/options', { params: { campaignId: id } }).subscribe((o) => {
      this.options.set(o);
      // Defaults: the first question and the campaign's whole range (months come newest first).
      this.f = {
        ...this.f, questionId: o.questions[0]?.id ?? null,
        fromScheduleId: o.months[o.months.length - 1]?.scheduleId ?? null, toScheduleId: o.months[0]?.scheduleId ?? null,
      };
      if (runAfter && this.canRun()) this.run();
    });
  }

  protected pickCity(id: number | null): void {
    this.f = { ...this.f, cityId: id, regionId: null, districtId: null };
    this.regions.set([]);
    this.districts.set([]);
    if (id) this.master.lookup('regions', id, true).subscribe((d) => this.regions.set(d));
  }

  protected pickRegion(id: number | null): void {
    this.f = { ...this.f, regionId: id, districtId: null };
    this.districts.set([]);
    if (id) this.master.lookup('districts', id, true).subscribe((d) => this.districts.set(d));
  }

  protected run(): void {
    if (!this.canRun()) return;
    const query = { ...this.f };
    this.loading.set(true);
    this.error.set(null);
    this.http.post<ChartData>('/api/reports/charts/manufacturer-yes-no', query)
      .pipe(finalize(() => this.loading.set(false)))
      .subscribe({
        next: (d) => {
          this.applied.set(query);
          this.entityOrder = new Map(this.manufacturersFor(query.questionId).map((m, i) => [m.id, i]));
          this.data.set(d);
          this.runs.update((n) => n + 1);
        },
        error: (e) => this.error.set(e?.error?.title ?? e?.message ?? 'Error'),
      });
  }

  protected exportChart(type: 'PNG' | 'SVG'): void {
    this.chart()?.export(type, 'manufacturer-yes-no');
  }

  protected exportExcel(): void {
    this.grid()?.excelExport({ fileName: 'manufacturer-yes-no.xlsx' });
  }

  private emptyFilters() {
    return {
      campaignId: null as number | null, questionId: null as number | null, yes: true,
      fromScheduleId: null as number | null, toScheduleId: null as number | null, manufacturerIds: [] as number[],
      cityId: null as number | null, regionId: null as number | null, districtId: null as number | null,
      chainId: null as number | null, outletTypeId: null as number | null,
    };
  }
}
