import { Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatListModule } from '@angular/material/list';
import { MatSelectModule } from '@angular/material/select';
import { TranslatePipe } from '@ngx-translate/core';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { Chain, PlanningService, ReportSetItem, ReportSetOptions, ReportSetRequest, Survey } from './planning.service';

export interface ScopeEntity { id: number; name: string; nameEn?: string | null; parent?: string | null }

export interface ReportSetDialogData {
  campaignId: number;
  surveyId: number;
  options: ReportSetOptions;
  entities: ScopeEntity[];
  /** Existing set to edit; with copy = true it pre-fills a new set (PLN-059). */
  source?: ReportSetItem;
  copy?: boolean;
}

/** Report set editor (legacy AddCampaign tab 2 panels, PLN-040..059). */
@Component({
  selector: 'ra-report-set-dialog',
  imports: [FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule, MatIconModule, MatListModule],
  template: `
    <h2 mat-dialog-title>{{ title() | translate }} · {{ surveyLabel() | translate }}</h2>
    <mat-dialog-content>
      <div class="form-grid">
        <mat-form-field class="full">
          <mat-label>{{ 'planning.report' | translate }}</mat-label>
          <mat-select [ngModel]="m.reportId" (ngModelChange)="m.reportId = $event; reportId.set($event)" required>
            @for (r of data.options.reports; track r.reportId) {
              <mat-option [value]="r.reportId">{{ lang.pick(r.reportName, r.reportNameEn) }} <span class="muted">({{ r.questionCount }})</span></mat-option>
            }
          </mat-select>
          @if (errors()['reportId']) { <mat-error>{{ errors()['reportId'] }}</mat-error> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'master.nameAr' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.reportSetName" required maxlength="255" dir="rtl" />
          @if (errors()['reportSetName']) { <mat-hint class="err">{{ errors()['reportSetName'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'master.nameEn' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.reportSetNameEn" required maxlength="255" dir="ltr" />
          @if (errors()['reportSetNameEn']) { <mat-hint class="err">{{ errors()['reportSetNameEn'] }}</mat-hint> }
          @else { <mat-hint>{{ 'planning.enNameHint' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.chain' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.chainId">
            <mat-option [value]="allChains">{{ 'common.all' | translate }}</mat-option>
            @for (c of data.options.chains; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.outletType' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.outletTypeId">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (c of data.options.outletTypes; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.presentation' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.presentationFormId">
            @for (c of data.options.presentationForms; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        @if (report()?.hasAnswerChoices) {
          <mat-form-field>
            <mat-label>{{ 'planning.answer' | translate }}</mat-label>
            <mat-select [(ngModel)]="m.answer">
              <mat-option [value]="null">—</mat-option>
              @for (a of report()!.answers; track a.id) { <mat-option [value]="a.name">{{ lang.pick(a.name, a.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.calculation' | translate }}</mat-label>
            <mat-select [(ngModel)]="m.calculationMethodId">
              <mat-option [value]="null">—</mat-option>
              @for (c of data.options.calculationMethods; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
        }
        @if (data.surveyId !== survey.Manufacturers) {
          <mat-form-field>
            <mat-label>{{ 'planning.groupedBy' | translate }}</mat-label>
            <mat-select [(ngModel)]="m.groupedBy">
              @for (g of groupings(); track g) { <mat-option [value]="g">{{ 'planning.group' + g | translate }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.headerGroupedBy' | translate }}</mat-label>
            <mat-select [(ngModel)]="m.headerGroupedBy">
              @for (g of groupings(); track g) { <mat-option [value]="g">{{ 'planning.group' + g | translate }}</mat-option> }
            </mat-select>
          </mat-form-field>
        }
        <mat-form-field class="full">
          <mat-label>{{ 'planning.headerNotes' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="m.headerNotes" rows="2" maxlength="255"></textarea>
        </mat-form-field>
      </div>

      <div class="entities">
        <div class="entities-head">
          <strong>{{ surveyLabel() | translate }}</strong>
          <span class="muted">{{ 'planning.selectedOf' | translate: { n: selected().size, t: data.entities.length } }}</span>
          <span class="spacer"></span>
          <button mat-button (click)="selectAll(true)">{{ 'planning.selectAll' | translate }}</button>
          <button mat-button (click)="selectAll(false)">{{ 'planning.clear' | translate }}</button>
        </div>
        <mat-form-field>
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'common.search' | translate }}</mat-label>
          <input matInput [ngModel]="filter()" (ngModelChange)="filter.set($event)" />
        </mat-form-field>
        <mat-selection-list class="list" (selectionChange)="onPick($event.options)">
          @for (e of visibleEntities(); track e.id) {
            <mat-list-option [value]="e.id" [selected]="selected().has(e.id)" togglePosition="before">
              <span matListItemTitle>{{ lang.pick(e.name, e.nameEn) }}</span>
              @if (e.parent) { <span matListItemLine class="muted">{{ e.parent }}</span> }
            </mat-list-option>
          }
        </mat-selection-list>
        @if (errors()['entityIds']) { <p class="err">{{ errors()['entityIds'] }}</p> }
        @if (!data.entities.length) { <p class="err">{{ 'planning.noScopeEntities' | translate }}</p> }
      </div>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || !m.reportId || !selected().size">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    mat-dialog-content { width: min(860px, 92vw); }
    .entities { margin-top: 12px; }
    .entities-head { display: flex; align-items: center; gap: 12px; margin-bottom: 8px; }
    .list { max-height: 280px; overflow: auto; border: 1px solid var(--mat-sys-outline-variant); border-radius: 10px; }
    .err { color: var(--mat-sys-error); }
  `,
})
export class ReportSetDialog {
  protected readonly data = inject<ReportSetDialogData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(PlanningService);
  private readonly ref = inject(MatDialogRef<ReportSetDialog>);
  protected readonly survey = Survey;
  protected readonly allChains = Chain.All;

  private readonly src = this.data.source;
  protected readonly m: ReportSetRequest = {
    surveyId: this.data.surveyId,
    reportId: this.src?.reportId ?? 0,
    reportSetName: this.data.copy ? '' : this.src?.reportSetName ?? '',
    reportSetNameEn: this.data.copy ? '' : this.src?.reportSetNameEn ?? '',
    chainId: this.src ? this.src.chainId ?? Chain.All : Chain.All,
    outletTypeId: this.src?.outletTypeId ?? null,
    answer: this.src?.answer ?? null,
    calculationMethodId: this.src?.calculationMethodId ?? null,
    // PLN-047: default presentation form is the second option.
    presentationFormId: this.src?.presentationFormId ?? this.data.options.presentationForms[1]?.id ?? this.data.options.presentationForms[0]?.id ?? null,
    groupedBy: this.src?.groupedBy ?? (this.data.surveyId === Survey.Products ? 4 : 3),
    headerGroupedBy: this.src?.headerGroupedBy ?? 3,
    headerNotes: this.src?.headerNotes ?? null,
    entityIds: [],
  };

  protected readonly selected = signal(new Set<number>((this.src?.entityIds ?? []).filter((id) => this.data.entities.some((e) => e.id === id))));
  protected readonly filter = signal('');
  protected readonly errors = signal<Record<string, string>>({});
  protected readonly saving = signal(false);
  protected readonly reportId = signal(this.m.reportId);

  protected readonly report = computed(() => this.data.options.reports.find((r) => r.reportId === this.reportId()));
  protected readonly groupings = computed(() => (this.data.surveyId === Survey.Products ? [1, 3, 4] : [1, 3]));
  protected readonly visibleEntities = computed(() => {
    const f = this.filter().trim().toLowerCase();
    return f ? this.data.entities.filter((e) => `${e.name} ${e.nameEn ?? ''} ${e.parent ?? ''}`.toLowerCase().includes(f)) : this.data.entities;
  });

  protected title(): string { return this.data.copy ? 'planning.copySet' : this.src ? 'planning.editSet' : 'planning.addSet'; }
  protected surveyLabel(): string {
    return this.data.surveyId === Survey.Manufacturers ? 'planning.manufacturers' : this.data.surveyId === Survey.Brands ? 'planning.brands' : 'planning.products';
  }

  protected onPick(options: { value: number; selected: boolean }[]): void {
    const s = new Set(this.selected());
    for (const o of options) { if (o.selected) s.add(o.value); else s.delete(o.value); }
    this.selected.set(s);
  }

  protected selectAll(on: boolean): void {
    const s = new Set(this.selected());
    for (const e of this.visibleEntities()) { if (on) s.add(e.id); else s.delete(e.id); }
    this.selected.set(s);
  }

  protected save(): void {
    this.saving.set(true);
    this.errors.set({});
    const body = { ...this.m, entityIds: [...this.selected()] };
    if (!this.report()?.hasAnswerChoices) { body.answer = null; body.calculationMethodId = null; }
    this.api.saveReportSet(this.data.campaignId, this.src && !this.data.copy ? this.src.reportSetId : null, body).subscribe({
      next: (r) => this.ref.close(r),
      error: (e) => { this.saving.set(false); this.errors.set(fieldErrors(e)); },
    });
  }
}
