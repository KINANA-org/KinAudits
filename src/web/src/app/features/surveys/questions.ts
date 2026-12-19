import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatCheckboxModule } from '@angular/material/checkbox';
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
import { ManufacturerSurvey, QuestionListItem, QuestionOptions, QuestionRequest, QuestionType, SurveysService } from './surveys.service';

/** Questions (legacy Admin/Questions/*, MD-250..261). */
@Component({
  selector: 'ra-questions',
  imports: [
    FormsModule, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.questions' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <button mat-flat-button (click)="edit()" [disabled]="!options()"><mat-icon>add</mat-icon>{{ 'common.add' | translate }}</button>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'common.search' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'surveys.questionType' | translate }}</mat-label>
          <mat-select [ngModel]="typeId()" (ngModelChange)="typeId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (t of options()?.questionTypes ?? []; track t.id) { <mat-option [value]="t.id">{{ lang.pick(t.name, t.nameEn) }}</mat-option> }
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
            <ng-container matColumnDef="text">
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.question' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <a class="link" (click)="edit(r)">{{ lang.pick(r.text, r.textEn) }}</a>
                @if (r.isAppRecord) { <span class="tag sys" [matTooltip]="'surveys.systemQuestionHint' | translate">{{ 'surveys.system' | translate }}</span> }
                @if (r.isCooler) { <span class="tag">{{ 'surveys.cooler' | translate }}</span> }
              </td>
            </ng-container>
            <ng-container matColumnDef="short">
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.shortText' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.shortText }}</td>
            </ng-container>
            <ng-container matColumnDef="type">
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.questionType' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ lang.pick(r.typeName, r.typeNameEn) }}</td>
            </ng-container>
            <ng-container matColumnDef="surveys">
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.relatedTo' | translate }}</th>
              <td mat-cell *matCellDef="let r">@for (s of r.surveyIds; track s) { <span class="tag">{{ surveyName(s) }}</span> }</td>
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
                @if (!r.isAppRecord) {
                  <button mat-icon-button (click)="remove(r)" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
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
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters .search { flex: 1 1 260px; }
    .filters mat-form-field { min-width: 220px; width: auto; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 300px); }
    table { width: 100%; }
    tr.inactive td { opacity: .55; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
    .tag { display: inline-block; margin: 2px; padding: 1px 8px; border-radius: 999px; font-size: 11px;
      background: var(--mat-sys-surface-container-high); }
    .tag.sys { background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
  `,
})
export class Questions {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(SurveysService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly cols = ['text', 'short', 'type', 'surveys', 'status', 'actions'];
  protected readonly rows = signal<QuestionListItem[]>([]);
  protected readonly options = signal<QuestionOptions | null>(null);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly typeId = signal<number | null>(null);
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ search: this.search(), questionTypeId: this.typeId(), status: this.status(), n: this.reload() }));

  constructor() {
    this.loadOptions();
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.questionList(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  private loadOptions(): void { this.api.questionOptions().subscribe((o) => this.options.set(o)); }

  protected surveyName(id: number): string {
    const s = this.options()?.surveys.find((x) => x.id === id);
    return s ? this.lang.pick(s.name, s.nameEn) : String(id);
  }

  protected edit(r?: QuestionListItem): void {
    this.dialog.open(QuestionDialog, { data: { id: r?.questionId ?? null, options: this.options()! }, width: '760px', maxWidth: '96vw' })
      .afterClosed().subscribe((saved) => {
        if (!saved) return;
        this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
        this.loadOptions();
        this.reload.update((n) => n + 1);
      });
  }

  protected toggle(r: QuestionListItem): void {
    if (r.isActive && !confirm(this.t.instant('master.confirmFreeze'))) return;
    this.api.setQuestionActive(r.questionId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: QuestionListItem): void {
    // MD-260: "…حذف هذا السؤال و التقارير المرتبطة به؟"
    if (!confirm(this.t.instant('surveys.confirmDeleteQuestion'))) return;
    this.api.deleteQuestion(r.questionId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.loadOptions();
      this.reload.update((n) => n + 1);
    });
  }
}

interface QuestionDialogData { id: number | null; options: QuestionOptions }

/** Add / update question (legacy AddQuestion.aspx + UpdateQuestion.aspx). */
@Component({
  selector: 'ra-question-dialog',
  imports: [FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule, MatCheckboxModule, MatSlideToggleModule, MatProgressBarModule, MatIconModule],
  template: `
    <h2 mat-dialog-title>{{ (data.id ? 'surveys.editQuestion' : 'surveys.addQuestion') | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      @if (isAppRecord()) { <p class="notice"><mat-icon>lock</mat-icon>{{ 'surveys.systemQuestionHint' | translate }}</p> }
      <div class="grid">
        <mat-form-field>
          <mat-label>{{ 'surveys.questionType' | translate }}</mat-label>
          <mat-select [ngModel]="m.questionTypeId" (ngModelChange)="setType($event)" [disabled]="!!data.id" required>
            @for (t of data.options.questionTypes; track t.id) { <mat-option [value]="t.id">{{ lang.pick(t.name, t.nameEn) }}</mat-option> }
          </mat-select>
          @if (err()['questionTypeId']) { <mat-hint class="err">{{ err()['questionTypeId'] }}</mat-hint> }
          @else if (data.id) { <mat-hint>{{ 'surveys.typeLocked' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'surveys.answerFormat' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.answerFormatId" [disabled]="isYesNo()" required>
            @for (f of data.options.answerFormats; track f.id) { <mat-option [value]="f.id">{{ lang.pick(f.name, f.nameEn) }}</mat-option> }
          </mat-select>
          @if (err()['answerFormatId']) { <mat-hint class="err">{{ err()['answerFormatId'] }}</mat-hint> }
        </mat-form-field>
        @if (typeId() === types.MultipleChoice || isYesNo()) {
          <mat-form-field class="full">
            <mat-label>{{ 'surveys.choiceList' | translate }}</mat-label>
            <mat-select [(ngModel)]="m.choiceListId" [disabled]="isYesNo()" required>
              @for (c of data.options.choiceLists; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
            @if (err()['choiceListId']) { <mat-hint class="err">{{ err()['choiceListId'] }}</mat-hint> }
          </mat-form-field>
        }
        <mat-form-field class="full">
          <mat-label>{{ 'surveys.textAr' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.text" required maxlength="255" dir="rtl" />
          @if (err()['text']) { <mat-hint class="err">{{ err()['text'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field class="full">
          <mat-label>{{ 'surveys.textEn' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.textEn" required maxlength="255" dir="ltr" />
          @if (err()['textEn']) { <mat-hint class="err">{{ err()['textEn'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'surveys.shortText' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.shortText" required maxlength="50" dir="rtl" />
          @if (err()['shortText']) { <mat-hint class="err">{{ err()['shortText'] }}</mat-hint> }
          @else { <mat-hint>{{ 'surveys.shortTextHint' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'surveys.dependsOn' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.dependQuestionId">
            <mat-option [value]="null">—</mat-option>
            @for (q of dependOptions(); track q.id) { <mat-option [value]="q.id">{{ lang.pick(q.name, q.nameEn) }}</mat-option> }
          </mat-select>
          @if (err()['dependQuestionId']) { <mat-hint class="err">{{ err()['dependQuestionId'] }}</mat-hint> }
        </mat-form-field>
      </div>

      <h3 class="section">{{ 'surveys.relatedTo' | translate }}</h3>
      <div class="checks">
        @for (s of data.options.surveys; track s.id) {
          <mat-checkbox [checked]="m.surveyIds.includes(s.id)" [disabled]="locked().includes(s.id) || coolerLocked()"
            (change)="toggleSurvey(s.id, $event.checked)">{{ lang.pick(s.name, s.nameEn) }}</mat-checkbox>
        }
        <mat-checkbox [(ngModel)]="m.isCooler" [disabled]="!coolerAllowed() || !!data.id">{{ 'surveys.coolerQuestion' | translate }}</mat-checkbox>
      </div>
      @if (err()['surveyIds']) { <p class="err small">{{ err()['surveyIds'] }}</p> }
      @if (err()['isCooler']) { <p class="err small">{{ err()['isCooler'] }}</p> }
      <p class="muted small">{{ (data.id ? 'surveys.surveysLockedHint' : 'surveys.newQuestionHint') | translate }}</p>

      <div class="grid">
        <mat-form-field class="full">
          <mat-label>{{ 'master.remarks' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="m.remarks" maxlength="255" rows="2"></textarea>
        </mat-form-field>
        @if (data.id) { <mat-slide-toggle [(ngModel)]="m.isActive">{{ 'common.active' | translate }}</mat-slide-toggle> }
      </div>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || loading()">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .section { margin: 8px 0; font-size: 14px; font-weight: 600; color: var(--mat-sys-primary); }
    .checks { display: flex; flex-wrap: wrap; gap: 4px 16px; }
    .notice { display: flex; gap: 8px; align-items: center; padding: 8px 12px; border-radius: 8px;
      background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
    .err { color: var(--mat-sys-error); }
    .small { font-size: 12px; }
  `,
})
export class QuestionDialog {
  protected readonly data = inject<QuestionDialogData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly ref = inject(MatDialogRef<QuestionDialog>);
  private readonly api = inject(SurveysService);
  protected readonly types = QuestionType;
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected readonly typeId = signal<number | null>(null);
  protected readonly surveys = signal<number[]>([]);
  /** MD-256: surveys already linked cannot be unlinked. */
  protected readonly locked = signal<number[]>([]);
  protected readonly coolerLocked = signal(false);
  protected readonly isAppRecord = signal(false);
  protected readonly isYesNo = computed(() => this.typeId() === QuestionType.YesNo);
  /** MD-253: the cooler flag needs exactly the manufacturer survey. */
  protected readonly coolerAllowed = computed(() => this.surveys().length === 1 && this.surveys()[0] === ManufacturerSurvey);
  protected readonly dependOptions = computed(() => this.data.options.questions.filter((q) => q.id !== this.data.id));
  protected m: QuestionRequest = {
    text: '', textEn: '', shortText: '', questionTypeId: null, answerFormatId: null, choiceListId: null, dependQuestionId: null,
    surveyIds: [], isCooler: false, remarks: '', isActive: true,
  };

  constructor() {
    if (!this.data.id) return;
    this.loading.set(true);
    this.api.question(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((q) => {
      this.m = {
        text: q.text, textEn: q.textEn, shortText: q.shortText, questionTypeId: q.questionTypeId, answerFormatId: q.answerFormatId,
        choiceListId: q.choiceListId ?? null, dependQuestionId: q.dependQuestionId ?? null, surveyIds: [...q.surveyIds],
        isCooler: q.isCooler, remarks: q.remarks ?? '', isActive: q.isActive,
      };
      this.typeId.set(q.questionTypeId);
      this.surveys.set([...q.surveyIds]);
      this.locked.set([...q.surveyIds]);
      this.coolerLocked.set(q.isCooler);
      this.isAppRecord.set(q.isAppRecord);
    });
  }

  /** MD-251: Yes/No forces the Yes/No list and the text format; other non-choice types clear the list. */
  protected setType(id: number): void {
    this.m.questionTypeId = id;
    this.typeId.set(id);
    if (id === QuestionType.YesNo) { this.m.choiceListId = 1; this.m.answerFormatId = 1; }
    else if (id !== QuestionType.MultipleChoice) this.m.choiceListId = null;
  }

  protected toggleSurvey(id: number, on: boolean): void {
    this.m.surveyIds = on ? [...this.m.surveyIds, id] : this.m.surveyIds.filter((x) => x !== id);
    this.surveys.set(this.m.surveyIds);
    if (!this.coolerAllowed()) this.m.isCooler = false;
  }

  protected save(): void {
    this.saving.set(true);
    const call = this.data.id ? this.api.updateQuestion(this.data.id, this.m) : this.api.createQuestion(this.m);
    call.subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
