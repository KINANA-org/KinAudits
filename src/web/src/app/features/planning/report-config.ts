import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MAT_DIALOG_DATA, MatDialog, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSlideToggleModule } from '@angular/material/slide-toggle';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Subject, debounceTime, finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem } from '../master/master.service';
import { ExecutionService, ReportListItem, ReportOptions, ReportType } from './execution.service';

/** Report definitions (legacy Admin/Reports/*; PLN-170..175): users build sum and percentage reports; system reports get a header edit only. */
@Component({
  selector: 'ra-report-config',
  imports: [
    FormsModule, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.reportConfig' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <div class="add">
          <button mat-flat-button (click)="edit(null, rt.Sum)" [disabled]="!options()"><mat-icon>functions</mat-icon>{{ 'reports.addSum' | translate }}</button>
          <button mat-flat-button (click)="edit(null, rt.Percentage)" [disabled]="!options()"><mat-icon>percent</mat-icon>{{ 'reports.addPercentage' | translate }}</button>
        </div>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'common.search' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'reports.survey' | translate }}</mat-label>
          <mat-select [ngModel]="surveyId()" (ngModelChange)="surveyId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (s of options()?.surveys ?? []; track s.id) { <mat-option [value]="s.id">{{ lang.pick(s.name, s.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'reports.type' | translate }}</mat-label>
          <mat-select [ngModel]="typeId()" (ngModelChange)="typeId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (t of options()?.reportTypes ?? []; track t.id) { <mat-option [value]="t.id">{{ lang.pick(t.name, t.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-button-toggle-group [ngModel]="status()" (ngModelChange)="status.set($event)" hideSingleSelectionIndicator>
          <mat-button-toggle value="all">{{ 'common.all' | translate }}</mat-button-toggle>
          <mat-button-toggle value="active">{{ 'common.active' | translate }}</mat-button-toggle>
          <mat-button-toggle value="inactive">{{ 'common.inactive' | translate }}</mat-button-toggle>
        </mat-button-toggle-group>
      </section>

      <section class="card table-card">
        @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
        <div class="table-scroll">
          <table mat-table [dataSource]="rows()">
            <ng-container matColumnDef="name">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.report' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <a class="link" (click)="edit(r)">{{ lang.pick(r.reportName, r.reportNameEn) }}</a>
                @if (!isCustom(r.reportTypeId)) { <span class="tag sys" [matTooltip]="'reports.systemHint' | translate">{{ 'surveys.system' | translate }}</span> }
              </td>
            </ng-container>
            <ng-container matColumnDef="type">
              <th mat-header-cell *matHeaderCellDef>{{ 'reports.type' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ typeName(r) }}</td>
            </ng-container>
            <ng-container matColumnDef="remarks">
              <th mat-header-cell *matHeaderCellDef>{{ 'master.remarks' | translate }}</th>
              <td mat-cell *matCellDef="let r" class="muted small">{{ r.remarks }}</td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r"><span class="status-chip" [class.off]="!r.isActive">{{ (r.isActive ? 'common.active' : 'common.inactive') | translate }}</span></td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <button mat-icon-button (click)="edit(r)" [matTooltip]="'common.edit' | translate"><mat-icon>edit</mat-icon></button>
                <button mat-icon-button (click)="toggle(r)" [matTooltip]="(r.isActive ? 'master.freeze' : 'master.activate') | translate">
                  <mat-icon>{{ r.isActive ? 'pause_circle' : 'play_circle' }}</mat-icon>
                </button>
                @if (isCustom(r.reportTypeId)) {
                  <button mat-icon-button (click)="remove(r)" [disabled]="!r.canDelete"
                    [matTooltip]="(r.canDelete ? 'common.delete' : 'reports.inUse') | translate"><mat-icon>delete</mat-icon></button>
                }
              </td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols" [class.inactive]="!r.isActive"></tr>
            <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="cols.length">{{ 'common.noData' | translate }}</td></tr>
          </table>
        </div>
      </section>
    </div>
  `,
  styles: `
    .add { display: flex; gap: 8px; flex-wrap: wrap; }
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters .search { flex: 1 1 260px; }
    .filters mat-form-field { min-width: 200px; width: auto; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 300px); }
    table { width: 100%; }
    tr.inactive td { opacity: .55; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .small { font-size: 12px; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
    .tag { display: inline-block; margin: 2px; padding: 1px 8px; border-radius: 999px; font-size: 11px; }
    .tag.sys { background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
  `,
})
export class ReportConfig {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(ExecutionService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly rt = ReportType;
  protected readonly cols = ['name', 'type', 'remarks', 'status', 'actions'];
  protected readonly rows = signal<ReportListItem[]>([]);
  protected readonly options = signal<ReportOptions | null>(null);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly surveyId = signal<number | null>(null);
  protected readonly typeId = signal<number | null>(null);
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({
    search: this.search(), surveyId: this.surveyId(), reportTypeId: this.typeId(),
    isActive: this.status() === 'all' ? null : this.status() === 'active', n: this.reload(),
  }));

  constructor() {
    this.api.reportOptions().subscribe((o) => this.options.set(o));
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.reports(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected isCustom(typeId: number): boolean { return typeId === ReportType.Sum || typeId === ReportType.Percentage; }

  protected typeName(r: ReportListItem): string {
    const t = this.options()?.reportTypes.find((x) => x.id === r.reportTypeId);
    return t ? this.lang.pick(t.name, t.nameEn) : r.reportTypeName;
  }

  protected edit(r: ReportListItem | null, newType?: number): void {
    const data: ReportDialogData = { id: r?.reportId ?? null, typeId: r?.reportTypeId ?? newType!, surveys: this.options()!.surveys };
    this.dialog.open(ReportDialog, { data, width: '720px', maxWidth: '96vw' }).afterClosed().subscribe((saved) => {
      if (!saved) return;
      this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }

  protected toggle(r: ReportListItem): void {
    if (r.isActive && !confirm(this.t.instant('master.confirmFreeze'))) return;
    this.api.setReportActive(r.reportId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: ReportListItem): void {
    if (!confirm(this.t.instant('reports.confirmDelete'))) return;
    this.api.deleteReport(r.reportId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}

interface ReportDialogData { id: number | null; typeId: number; surveys: LookupItem[] }

/** Add / update a report (legacy AddSumReport, AddPercentageReport, UpdateReport). */
@Component({
  selector: 'ra-report-dialog',
  imports: [FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatSlideToggleModule, MatButtonModule, MatProgressBarModule, MatIconModule],
  template: `
    <h2 mat-dialog-title>{{ title() | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      @if (!custom) { <p class="notice"><mat-icon>lock</mat-icon>{{ 'reports.systemHint' | translate }}</p> }
      <div class="grid">
        @if (custom) {
          <mat-form-field class="full">
            <mat-label>{{ 'reports.survey' | translate }}</mat-label>
            <mat-select [ngModel]="surveyId" (ngModelChange)="setSurvey($event)" [disabled]="!!data.id" required>
              @for (s of data.surveys; track s.id) { <mat-option [value]="s.id">{{ lang.pick(s.name, s.nameEn) }}</mat-option> }
            </mat-select>
            @if (err()['surveyId']) { <mat-hint class="err">{{ err()['surveyId'] }}</mat-hint> }
            @else if (data.id) { <mat-hint>{{ 'reports.surveyLocked' | translate }}</mat-hint> }
          </mat-form-field>
        }
        <mat-form-field>
          <mat-label>{{ 'reports.nameAr' | translate }}</mat-label>
          <input matInput [(ngModel)]="name" required maxlength="255" dir="rtl" />
          @if (err()['reportName']) { <mat-hint class="err">{{ err()['reportName'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'reports.nameEn' | translate }}</mat-label>
          <input matInput [(ngModel)]="nameEn" required maxlength="255" dir="ltr" />
          @if (err()['reportNameEn']) { <mat-hint class="err">{{ err()['reportNameEn'] }}</mat-hint> }
        </mat-form-field>

        @if (data.typeId === rt.Sum) {
          <mat-form-field class="full">
            <mat-label>{{ 'reports.sumQuestions' | translate }}</mat-label>
            <mat-select [(ngModel)]="questionIds" multiple [disabled]="!surveyId">
              @for (q of questions(); track q.id) { <mat-option [value]="q.id">{{ lang.pick(q.name, q.nameEn) }}</mat-option> }
            </mat-select>
            @if (err()['questionIds']) { <mat-hint class="err">{{ err()['questionIds'] }}</mat-hint> }
            @else { <mat-hint>{{ 'reports.sumHint' | translate }}</mat-hint> }
          </mat-form-field>
        }
        @if (data.typeId === rt.Percentage) {
          <mat-form-field>
            <mat-label>{{ 'reports.numerator' | translate }}</mat-label>
            <mat-select [(ngModel)]="numeratorId" [disabled]="!surveyId">
              @for (q of questions(); track q.id) { <mat-option [value]="q.id">{{ lang.pick(q.name, q.nameEn) }}</mat-option> }
            </mat-select>
            @if (err()['numeratorQuestionId']) { <mat-hint class="err">{{ err()['numeratorQuestionId'] }}</mat-hint> }
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'reports.denominator' | translate }}</mat-label>
            <mat-select [(ngModel)]="denominatorId" [disabled]="!surveyId">
              @for (q of questions(); track q.id) { <mat-option [value]="q.id">{{ lang.pick(q.name, q.nameEn) }}</mat-option> }
            </mat-select>
            @if (err()['denominatorQuestionId']) { <mat-hint class="err">{{ err()['denominatorQuestionId'] }}</mat-hint> }
            @else { <mat-hint>{{ 'reports.percentageHint' | translate }}</mat-hint> }
          </mat-form-field>
        }

        <mat-form-field class="full">
          <mat-label>{{ 'master.remarks' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="remarks" maxlength="255" rows="2"></textarea>
          @if (err()['remarks']) { <mat-hint class="err">{{ err()['remarks'] }}</mat-hint> }
        </mat-form-field>
        @if (!custom) { <mat-slide-toggle [(ngModel)]="isActive">{{ 'common.active' | translate }}</mat-slide-toggle> }
      </div>
      @if (!custom && systemQuestions().length) {
        <h3 class="section">{{ 'reports.questions' | translate }}</h3>
        <ul class="qs">@for (q of systemQuestions(); track q) { <li>{{ q }}</li> }</ul>
      }
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || loading()">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .section { margin: 12px 0 4px; font-size: 14px; font-weight: 600; color: var(--mat-sys-primary); }
    .qs { margin: 0; padding-inline-start: 20px; font-size: 13px; }
    .notice { display: flex; gap: 8px; align-items: center; padding: 8px 12px; border-radius: 8px;
      background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
    .err { color: var(--mat-sys-error); }
  `,
})
export class ReportDialog {
  protected readonly data = inject<ReportDialogData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly ref = inject(MatDialogRef<ReportDialog>);
  private readonly api = inject(ExecutionService);
  protected readonly rt = ReportType;
  protected readonly custom = this.data.typeId === ReportType.Sum || this.data.typeId === ReportType.Percentage;
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected readonly questions = signal<LookupItem[]>([]);
  protected readonly systemQuestions = signal<string[]>([]);
  protected surveyId: number | null = null;
  protected name = '';
  protected nameEn = '';
  protected remarks = '';
  protected isActive = true;
  protected questionIds: number[] = [];
  protected numeratorId: number | null = null;
  protected denominatorId: number | null = null;

  protected title(): string {
    if (!this.custom) return 'reports.editSystem';
    const kind = this.data.typeId === ReportType.Sum ? 'Sum' : 'Percentage';
    return `reports.${this.data.id ? 'edit' : 'add'}${kind}`;
  }

  constructor() {
    if (!this.data.id) return;
    this.loading.set(true);
    this.api.report(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((r) => {
      this.name = r.reportName;
      this.nameEn = r.reportNameEn;
      this.remarks = r.remarks ?? '';
      this.isActive = r.isActive;
      this.surveyId = r.surveyIds[0] ?? null;
      this.questionIds = r.questions.map((q) => q.questionId);
      this.numeratorId = r.numeratorQuestionId ?? null;
      this.denominatorId = r.denominatorQuestionId ?? null;
      this.systemQuestions.set(r.questions.map((q) => this.lang.pick(q.questionText, q.questionTextEn)));
      if (this.custom && this.surveyId) this.loadQuestions(this.surveyId);
    });
  }

  private loadQuestions(surveyId: number): void { this.api.candidateQuestions(surveyId).subscribe((q) => this.questions.set(q)); }

  protected setSurvey(id: number): void {
    this.surveyId = id;
    this.questionIds = [];
    this.numeratorId = this.denominatorId = null;
    this.loadQuestions(id);
  }

  protected save(): void {
    const head = { reportName: this.name, reportNameEn: this.nameEn, remarks: this.remarks || null };
    const call = !this.custom
      ? this.api.saveHeader(this.data.id!, { ...head, isActive: this.isActive })
      : this.data.typeId === ReportType.Sum
        ? this.api.saveSum(this.data.id, { ...head, surveyId: this.surveyId, questionIds: this.questionIds })
        : this.api.savePercentage(this.data.id, { ...head, surveyId: this.surveyId, numeratorQuestionId: this.numeratorId, denominatorQuestionId: this.denominatorId });
    this.saving.set(true);
    call.subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
