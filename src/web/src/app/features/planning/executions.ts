import { DatePipe } from '@angular/common';
import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialog, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatRadioModule } from '@angular/material/radio';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { ExecutionListItem, ExecutionOptions, ExecutionRequest, ExecutionService, ExecutionStatus, Interval } from './execution.service';
import { PlanningService } from './planning.service';

/**
 * Execution definitions (legacy Admin/Execution/Executions, AddExecution, UpdateExecution; PLN-120..142).
 * Running an execution and downloading its files (PLN-143+) belong to a later wave: those buttons stay disabled.
 */
@Component({
  selector: 'ra-executions',
  imports: [
    FormsModule, DatePipe, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.executions' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <button mat-flat-button (click)="edit()"><mat-icon>add</mat-icon>{{ 'common.add' | translate }}</button>
      </header>

      <section class="card filters">
        <mat-form-field>
          <mat-label>{{ 'planning.deal' | translate }}</mat-label>
          <mat-select [ngModel]="dealId()" (ngModelChange)="setDeal($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (d of deals(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
          <mat-select [ngModel]="campaignId()" (ngModelChange)="campaignId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (c of campaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field class="narrow">
          <mat-label>{{ 'planning.month' | translate }}</mat-label>
          <mat-select [ngModel]="month()" (ngModelChange)="month.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (m of months; track m) { <mat-option [value]="m">{{ m }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field class="narrow">
          <mat-label>{{ 'planning.year' | translate }}</mat-label>
          <mat-select [ngModel]="year()" (ngModelChange)="year.set($event)" [disabled]="!month()">
            @for (y of years; track y) { <mat-option [value]="y">{{ y }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'common.status' | translate }}</mat-label>
          <mat-select [ngModel]="statusId()" (ngModelChange)="statusId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (s of statuses(); track s.id) { <mat-option [value]="s.id">{{ lang.pick(s.name, s.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
      </section>

      <section class="card table-card">
        @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
        <div class="table-scroll">
          <table mat-table [dataSource]="rows()">
            <ng-container matColumnDef="name">
              <th mat-header-cell *matHeaderCellDef>{{ 'executions.name' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                @if (r.canEdit) { <a class="link" (click)="edit(r)">{{ lang.pick(r.executionName, r.executionNameEn) }}</a> }
                @else { {{ lang.pick(r.executionName, r.executionNameEn) }} }
              </td>
            </ng-container>
            <ng-container matColumnDef="campaign">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.campaign' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ lang.pick(r.campaignName, r.campaignNameEn) }}</td>
            </ng-container>
            <ng-container matColumnDef="window">
              <th mat-header-cell *matHeaderCellDef>{{ 'executions.window' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <span class="tag">{{ intervalName(r.intervalTypeId) }}</span>
                <span class="small">{{ windowText(r) }}</span>
              </td>
            </ng-container>
            <ng-container matColumnDef="started">
              <th mat-header-cell *matHeaderCellDef>{{ 'executions.created' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.executionStartTime | date: 'dd/MM/yyyy HH:mm' }}</td>
            </ng-container>
            <ng-container matColumnDef="ended">
              <th mat-header-cell *matHeaderCellDef>{{ 'executions.finished' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ (r.executionEndTime | date: 'dd/MM/yyyy HH:mm') ?? '—' }}</td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <span class="status-chip" [class.ok]="r.statusId === st.Done" [class.warn]="r.statusId === st.InProgress" [class.off]="r.statusId === st.Error">{{ statusName(r) }}</span>
              </td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <span [matTooltip]="'executions.runLater' | translate">
                  <button mat-icon-button disabled><mat-icon>play_arrow</mat-icon></button>
                </span>
                <span [matTooltip]="'executions.runLater' | translate">
                  <button mat-icon-button disabled><mat-icon>download</mat-icon></button>
                </span>
                <button mat-icon-button (click)="edit(r)" [disabled]="!r.canEdit"
                  [matTooltip]="(r.canEdit ? 'common.edit' : 'executions.lockedHint') | translate"><mat-icon>edit</mat-icon></button>
                <button mat-icon-button (click)="remove(r)" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
              </td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols"></tr>
            <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="cols.length">{{ 'common.noData' | translate }}</td></tr>
          </table>
        </div>
      </section>
      <p class="muted small note"><mat-icon inline>info</mat-icon> {{ 'executions.runLater' | translate }}</p>
    </div>
  `,
  styles: `
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters mat-form-field { min-width: 200px; width: auto; }
    .filters mat-form-field.narrow { min-width: 110px; width: 120px; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 320px); }
    table { width: 100%; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .small { font-size: 12px; }
    .note { display: flex; gap: 6px; align-items: center; margin-top: 12px; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
    .tag { display: inline-block; margin-inline-end: 6px; padding: 1px 8px; border-radius: 999px; font-size: 11px;
      background: var(--mat-sys-surface-container-high); }
  `,
})
export class Executions {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(ExecutionService);
  private readonly planning = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly st = ExecutionStatus;
  protected readonly cols = ['name', 'campaign', 'window', 'started', 'ended', 'status', 'actions'];
  protected readonly months = Array.from({ length: 12 }, (_, i) => i + 1);
  protected readonly years = Array.from({ length: 12 }, (_, i) => new Date().getFullYear() - i);
  protected readonly rows = signal<ExecutionListItem[]>([]);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly campaigns = signal<LookupItem[]>([]);
  protected readonly options = signal<ExecutionOptions | null>(null);
  protected readonly statuses = computed(() => this.options()?.statuses ?? []);
  protected readonly loading = signal(false);
  protected readonly dealId = signal<number | null>(null);
  protected readonly campaignId = signal<number | null>(null);
  protected readonly month = signal<number | null>(null);
  protected readonly year = signal<number>(new Date().getFullYear());
  protected readonly statusId = signal<number | null>(null);
  private readonly reload = signal(0);
  private readonly query = computed(() => ({
    dealId: this.dealId(), campaignId: this.campaignId(), statusId: this.statusId(),
    month: this.month(), year: this.month() ? this.year() : null, n: this.reload(),
  }));

  constructor() {
    this.master.lookup('deals', null, true).subscribe((d) => this.deals.set(d));
    this.planning.campaignOptions(null).subscribe((c) => this.campaigns.set(c));
    this.api.executionOptions(null).subscribe((o) => this.options.set(o));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.executions(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected setDeal(id: number | null): void {
    this.dealId.set(id);
    this.campaignId.set(null);
    this.planning.campaignOptions(id).subscribe((c) => this.campaigns.set(c));
  }

  protected intervalName(id: number): string {
    const i = this.options()?.intervalTypes.find((x) => x.id === id);
    return i ? this.lang.pick(i.name, i.nameEn) : '';
  }

  protected statusName(r: ExecutionListItem): string {
    const s = this.statuses().find((x) => x.id === r.statusId);
    return s ? this.lang.pick(s.name, s.nameEn) : r.statusName;
  }

  protected windowText(r: ExecutionListItem): string {
    const arrow = this.lang.pick('←', '→');
    const span = (a?: string | null, b?: string | null) => (!a ? '' : !b || a === b ? a : `${a} ${arrow} ${b}`);
    const p = this.lang.pick.bind(this.lang);
    if (r.intervalTypeId === Interval.Periods) return span(p(r.fromPeriodName, r.fromPeriodNameEn), p(r.toPeriodName, r.toPeriodNameEn));
    if (r.intervalTypeId === Interval.Schedules) return span(p(r.fromScheduleName, r.fromScheduleNameEn), p(r.toScheduleName, r.toScheduleNameEn));
    const d = (s?: string | null) => (s ? s.split('-').reverse().join('/') : '');
    return span(d(r.fromDate), d(r.toDate));
  }

  protected edit(r?: ExecutionListItem): void {
    this.dialog.open(ExecutionDialog, { data: { id: r?.executionId ?? null, deals: this.deals() }, width: '720px', maxWidth: '96vw' })
      .afterClosed().subscribe((saved) => {
        if (!saved) return;
        this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
        this.reload.update((n) => n + 1);
      });
  }

  protected remove(r: ExecutionListItem): void {
    if (!confirm(this.t.instant('executions.confirmDelete'))) return;
    this.api.deleteExecution(r.executionId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}

interface ExecutionDialogData { id: number | null; deals: LookupItem[] }

/** Add / update execution (legacy AddExecution.aspx + UpdateExecution.aspx). Names are generated by the API (PLN-124). */
@Component({
  selector: 'ra-execution-dialog',
  imports: [FormsModule, DatePipe, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatRadioModule, MatButtonModule, MatProgressBarModule, MatIconModule],
  template: `
    <h2 mat-dialog-title>{{ (data.id ? 'executions.edit' : 'executions.add') | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      <div class="grid">
        <mat-form-field>
          <mat-label>{{ 'planning.deal' | translate }}</mat-label>
          <mat-select [ngModel]="dealId()" (ngModelChange)="setDeal($event)" required>
            @for (d of data.deals; track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
          <mat-select [ngModel]="m.campaignId" (ngModelChange)="setCampaign($event)" [disabled]="!dealId()" required>
            @for (c of campaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
          @if (err()['campaignId']) { <mat-hint class="err">{{ err()['campaignId'] }}</mat-hint> }
        </mat-form-field>
      </div>

      <h3 class="section">{{ 'executions.window' | translate }}</h3>
      <mat-radio-group [(ngModel)]="m.intervalTypeId" class="radios">
        @for (i of options()?.intervalTypes ?? []; track i.id) { <mat-radio-button [value]="i.id">{{ lang.pick(i.name, i.nameEn) }}</mat-radio-button> }
      </mat-radio-group>
      @if (err()['intervalTypeId']) { <p class="err small">{{ err()['intervalTypeId'] }}</p> }

      <div class="grid">
        @switch (m.intervalTypeId) {
          @case (iv.Periods) {
            <mat-form-field>
              <mat-label>{{ 'executions.fromPeriod' | translate }}</mat-label>
              <mat-select [(ngModel)]="m.fromPeriodId" [disabled]="!m.campaignId">
                @for (p of options()?.periods ?? []; track p.id) { <mat-option [value]="p.id">{{ lang.pick(p.name, p.nameEn) }}</mat-option> }
              </mat-select>
              @if (err()['fromPeriodId']) { <mat-hint class="err">{{ err()['fromPeriodId'] }}</mat-hint> }
              @else if (m.campaignId && !(options()?.periods ?? []).length) { <mat-hint>{{ 'executions.noPeriods' | translate }}</mat-hint> }
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'executions.toPeriod' | translate }}</mat-label>
              <mat-select [(ngModel)]="m.toPeriodId" [disabled]="!m.campaignId">
                @for (p of options()?.periods ?? []; track p.id) { <mat-option [value]="p.id">{{ lang.pick(p.name, p.nameEn) }}</mat-option> }
              </mat-select>
              @if (err()['toPeriodId']) { <mat-hint class="err">{{ err()['toPeriodId'] }}</mat-hint> }
            </mat-form-field>
          }
          @case (iv.Schedules) {
            <mat-form-field>
              <mat-label>{{ 'executions.fromMonth' | translate }}</mat-label>
              <mat-select [(ngModel)]="m.fromScheduleId">
                @for (s of options()?.schedules ?? []; track s.scheduleId) { <mat-option [value]="s.scheduleId">{{ lang.pick(s.nameAr, s.name) }}</mat-option> }
              </mat-select>
              @if (err()['fromScheduleId']) { <mat-hint class="err">{{ err()['fromScheduleId'] }}</mat-hint> }
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'executions.toMonth' | translate }}</mat-label>
              <mat-select [(ngModel)]="m.toScheduleId">
                @for (s of options()?.schedules ?? []; track s.scheduleId) { <mat-option [value]="s.scheduleId">{{ lang.pick(s.nameAr, s.name) }}</mat-option> }
              </mat-select>
              @if (err()['toScheduleId']) { <mat-hint class="err">{{ err()['toScheduleId'] }}</mat-hint> }
            </mat-form-field>
          }
          @case (iv.Dates) {
            <mat-form-field>
              <mat-label>{{ 'planning.from' | translate }}</mat-label>
              <input matInput type="date" [(ngModel)]="m.fromDate" [max]="m.toDate ?? ''" />
              @if (err()['fromDate']) { <mat-hint class="err">{{ err()['fromDate'] }}</mat-hint> }
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.to' | translate }}</mat-label>
              <input matInput type="date" [(ngModel)]="m.toDate" [min]="m.fromDate ?? ''" />
              @if (err()['toDate']) { <mat-hint class="err">{{ err()['toDate'] }}</mat-hint> }
            </mat-form-field>
          }
        }
        <mat-form-field class="full">
          <mat-label>{{ 'planning.headerNotes' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.headerNotes" maxlength="255" />
          @if (err()['headerNotes']) { <mat-hint class="err">{{ err()['headerNotes'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field class="full">
          <mat-label>{{ 'master.remarks' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="m.remarks" maxlength="255" rows="2"></textarea>
          @if (err()['remarks']) { <mat-hint class="err">{{ err()['remarks'] }}</mat-hint> }
        </mat-form-field>
      </div>
      @if (window(); as w) {
        <p class="muted small">{{ 'executions.windowIs' | translate }} {{ w.start | date: 'dd/MM/yyyy' }} – {{ w.end | date: 'dd/MM/yyyy' }}</p>
      }
      <p class="muted small">{{ 'executions.nameHint' | translate }}</p>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || loading() || !m.campaignId">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .section { margin: 8px 0; font-size: 14px; font-weight: 600; color: var(--mat-sys-primary); }
    .radios { display: flex; flex-wrap: wrap; gap: 8px 24px; margin-bottom: 12px; }
    .err { color: var(--mat-sys-error); }
    .small { font-size: 12px; }
  `,
})
export class ExecutionDialog {
  protected readonly data = inject<ExecutionDialogData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly ref = inject(MatDialogRef<ExecutionDialog>);
  private readonly api = inject(ExecutionService);
  private readonly planning = inject(PlanningService);
  protected readonly iv = Interval;
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected readonly dealId = signal<number | null>(null);
  protected readonly campaigns = signal<LookupItem[]>([]);
  protected readonly options = signal<ExecutionOptions | null>(null);
  protected readonly window = signal<{ start: string; end: string } | null>(null);
  protected m: ExecutionRequest = { campaignId: null, intervalTypeId: Interval.Periods, headerNotes: '', remarks: '' };

  constructor() {
    if (!this.data.id) { this.loadOptions(null); return; }
    this.loading.set(true);
    this.api.execution(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((e) => {
      this.dealId.set(e.dealId);
      this.planning.campaignOptions(e.dealId).subscribe((c) => this.campaigns.set(c));
      this.loadOptions(e.campaignId);
      this.m = {
        campaignId: e.campaignId, intervalTypeId: e.intervalTypeId, fromPeriodId: e.fromPeriodId, toPeriodId: e.toPeriodId,
        fromScheduleId: e.fromScheduleId, toScheduleId: e.toScheduleId, fromDate: e.fromDate, toDate: e.toDate,
        headerNotes: e.headerNotes ?? '', remarks: e.remarks ?? '',
      };
      if (e.windowStart && e.windowEnd) this.window.set({ start: e.windowStart, end: e.windowEnd });
    });
  }

  private loadOptions(campaignId: number | null): void { this.api.executionOptions(campaignId).subscribe((o) => this.options.set(o)); }

  protected setDeal(id: number): void {
    this.dealId.set(id);
    this.m.campaignId = null;
    this.planning.campaignOptions(id).subscribe((c) => this.campaigns.set(c));
  }

  protected setCampaign(id: number): void {
    this.m.campaignId = id;
    this.m.fromPeriodId = this.m.toPeriodId = null;
    this.loadOptions(id);
  }

  protected save(): void {
    const i = this.m.intervalTypeId;
    // Only the chosen interval's fields are sent; the API stores the others as NULL.
    const body: ExecutionRequest = {
      campaignId: this.m.campaignId, intervalTypeId: i, headerNotes: this.m.headerNotes || null, remarks: this.m.remarks || null,
      fromPeriodId: i === Interval.Periods ? this.m.fromPeriodId : null, toPeriodId: i === Interval.Periods ? this.m.toPeriodId : null,
      fromScheduleId: i === Interval.Schedules ? this.m.fromScheduleId : null, toScheduleId: i === Interval.Schedules ? this.m.toScheduleId : null,
      fromDate: i === Interval.Dates ? this.m.fromDate || null : null, toDate: i === Interval.Dates ? this.m.toDate || null : null,
    };
    this.saving.set(true);
    this.api.saveExecution(this.data.id, body).subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
