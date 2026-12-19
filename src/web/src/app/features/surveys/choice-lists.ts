import { CdkDragDrop, DragDropModule, moveItemInArray } from '@angular/cdk/drag-drop';
import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MAT_DIALOG_DATA, MatDialog, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSlideToggleModule } from '@angular/material/slide-toggle';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Subject, debounceTime, finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { ChoiceItem, ChoiceListItem, ChoiceListRequest, SurveysService } from './surveys.service';

/** Choice lists (legacy Admin/ChoiceList/*, MD-240..248). */
@Component({
  selector: 'ra-choice-lists',
  imports: [
    FormsModule, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatButtonModule, MatButtonToggleModule,
    MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.choiceLists' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <button mat-flat-button (click)="edit()"><mat-icon>add</mat-icon>{{ 'common.add' | translate }}</button>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'common.search' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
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
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.listName' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <a class="link" (click)="edit(r)">{{ lang.pick(r.name, r.nameEn) }}</a>
                @if (r.isAppRecord) { <span class="system" [matTooltip]="'surveys.systemHint' | translate">{{ 'surveys.system' | translate }}</span> }
              </td>
            </ng-container>
            <ng-container matColumnDef="choices">
              <th mat-header-cell *matHeaderCellDef>{{ 'surveys.choices' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.choices }}</td>
            </ng-container>
            <ng-container matColumnDef="questions">
              <th mat-header-cell *matHeaderCellDef>{{ 'nav.questions' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.questions }}</td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r"><span class="status-chip" [class.off]="!r.isActive">{{ (r.isActive ? 'common.active' : 'common.inactive') | translate }}</span></td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <button mat-icon-button (click)="edit(r)" [matTooltip]="(r.isAppRecord ? 'surveys.view' : 'common.edit') | translate">
                  <mat-icon>{{ r.isAppRecord ? 'visibility' : 'edit' }}</mat-icon>
                </button>
                <button mat-icon-button (click)="toggle(r)" [disabled]="r.isAppRecord" [matTooltip]="(r.isActive ? 'master.freeze' : 'master.activate') | translate">
                  <mat-icon>{{ r.isActive ? 'pause_circle' : 'play_circle' }}</mat-icon>
                </button>
                <button mat-icon-button (click)="remove(r)" [disabled]="r.isAppRecord || r.questions > 0"
                  [matTooltip]="(r.questions > 0 ? 'surveys.listInUse' : 'common.delete') | translate">
                  <mat-icon>delete</mat-icon>
                </button>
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
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 300px); }
    table { width: 100%; }
    tr.inactive td { opacity: .55; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
    .system { margin-inline-start: 8px; font-size: 11px; padding: 1px 8px; border-radius: 999px;
      background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
  `,
})
export class ChoiceLists {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(SurveysService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly cols = ['name', 'choices', 'questions', 'status', 'actions'];
  protected readonly rows = signal<ChoiceListItem[]>([]);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ search: this.search(), status: this.status(), n: this.reload() }));

  constructor() {
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.choiceLists(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected edit(r?: ChoiceListItem): void {
    this.dialog.open(ChoiceListDialog, { data: { id: r?.choiceListId ?? null }, width: '720px', maxWidth: '96vw' })
      .afterClosed().subscribe((saved) => {
        if (!saved) return;
        this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
        this.reload.update((n) => n + 1);
      });
  }

  protected toggle(r: ChoiceListItem): void {
    if (r.isActive && !confirm(this.t.instant('master.confirmFreeze'))) return;
    this.api.setChoiceListActive(r.choiceListId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: ChoiceListItem): void {
    if (!confirm(this.t.instant('surveys.confirmDeleteList'))) return;
    this.api.deleteChoiceList(r.choiceListId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}

/** Add / update a choice list with its choices (AddChoiceList, UpdateChoiceList, UpdateChoices). */
@Component({
  selector: 'ra-choice-list-dialog',
  imports: [FormsModule, TranslatePipe, DragDropModule, MatDialogModule, MatFormFieldModule, MatInputModule, MatButtonModule, MatIconModule, MatSlideToggleModule, MatProgressBarModule, MatTooltipModule],
  template: `
    <h2 mat-dialog-title>{{ title() | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      @if (readOnly()) { <p class="notice"><mat-icon>lock</mat-icon>{{ 'surveys.systemHint' | translate }}</p> }
      <div class="grid">
        <mat-form-field>
          <mat-label>{{ 'master.nameAr' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.name" [readonly]="readOnly()" required maxlength="255" dir="rtl" />
          @if (err()['name']) { <mat-hint class="err">{{ err()['name'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'master.nameEn' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.nameEn" [readonly]="readOnly()" required maxlength="255" dir="ltr" />
          @if (err()['nameEn']) { <mat-hint class="err">{{ err()['nameEn'] }}</mat-hint> }
        </mat-form-field>
      </div>

      <h3 class="section">{{ 'surveys.choices' | translate }}</h3>
      @if (err()['choices']) { <p class="err small">{{ err()['choices'] }}</p> }
      <div cdkDropList (cdkDropListDropped)="drop($event)" [cdkDropListDisabled]="readOnly()" class="choices">
        @for (c of m.choices; track $index; let i = $index) {
          <div class="choice" cdkDrag>
            <span class="order">{{ i + 1 }}</span>
            @if (!readOnly()) { <mat-icon class="handle" cdkDragHandle>drag_indicator</mat-icon> }
            <mat-form-field subscriptSizing="dynamic">
              <mat-label>{{ 'surveys.choiceAr' | translate }}</mat-label>
              <input matInput [(ngModel)]="c.text" [readonly]="readOnly()" maxlength="255" dir="rtl" />
              @if (err()['choices[' + i + '].text']) { <mat-hint class="err">{{ err()['choices[' + i + '].text'] }}</mat-hint> }
            </mat-form-field>
            <mat-form-field subscriptSizing="dynamic">
              <mat-label>{{ 'surveys.choiceEn' | translate }}</mat-label>
              <input matInput [(ngModel)]="c.textEn" [readonly]="readOnly()" maxlength="255" dir="ltr" />
              @if (err()['choices[' + i + '].textEn']) { <mat-hint class="err">{{ err()['choices[' + i + '].textEn'] }}</mat-hint> }
            </mat-form-field>
            @if (!readOnly()) {
              <button mat-icon-button (click)="removeChoice(i)" [matTooltip]="'common.delete' | translate"><mat-icon>close</mat-icon></button>
            }
          </div>
        }
      </div>
      @if (!readOnly()) {
        <button mat-stroked-button (click)="addChoice()"><mat-icon>add</mat-icon>{{ 'surveys.addChoice' | translate }}</button>
        <p class="muted small">{{ 'surveys.choicesHint' | translate }}</p>
      }

      <div class="grid">
        <mat-form-field class="full">
          <mat-label>{{ 'master.remarks' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="m.remarks" [readonly]="readOnly()" maxlength="255" rows="2"></textarea>
        </mat-form-field>
        @if (data.id && !readOnly()) { <mat-slide-toggle [(ngModel)]="m.isActive">{{ 'common.active' | translate }}</mat-slide-toggle> }
      </div>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ (readOnly() ? 'common.close' : 'common.cancel') | translate }}</button>
      @if (!readOnly()) { <button mat-flat-button (click)="save()" [disabled]="saving() || loading()">{{ 'common.save' | translate }}</button> }
    </mat-dialog-actions>
  `,
  styles: `
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .section { margin: 12px 0 8px; font-size: 14px; font-weight: 600; color: var(--mat-sys-primary); }
    .choices { display: flex; flex-direction: column; gap: 8px; margin-bottom: 12px; }
    .choice { display: grid; grid-template-columns: 28px auto 1fr 1fr auto; gap: 8px; align-items: center;
      background: var(--mat-sys-surface-container-low); border-radius: 12px; padding: 8px; }
    .choice:has(.handle) { }
    .order { font-weight: 600; text-align: center; opacity: .7; }
    .handle { cursor: grab; opacity: .6; }
    .cdk-drag-preview { box-shadow: 0 6px 20px rgba(0,0,0,.2); }
    .cdk-drag-placeholder { opacity: .3; }
    .notice { display: flex; gap: 8px; align-items: center; padding: 8px 12px; border-radius: 8px;
      background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
    .err { color: var(--mat-sys-error); }
    .small { font-size: 12px; }
  `,
})
export class ChoiceListDialog {
  protected readonly data = inject<{ id: number | null }>(MAT_DIALOG_DATA);
  private readonly ref = inject(MatDialogRef<ChoiceListDialog>);
  private readonly api = inject(SurveysService);
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly readOnly = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected readonly title = computed(() => this.readOnly() ? 'nav.choiceLists' : this.data.id ? 'surveys.editList' : 'surveys.addList');
  protected m: ChoiceListRequest = { name: '', nameEn: '', remarks: '', isActive: true, choices: [{ text: '', textEn: '' }, { text: '', textEn: '' }] };

  constructor() {
    if (!this.data.id) return;
    this.loading.set(true);
    this.api.choiceList(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((d) => {
      this.readOnly.set(d.isAppRecord);
      this.m = { name: d.name, nameEn: d.nameEn ?? '', remarks: d.remarks ?? '', isActive: d.isActive, choices: d.choices.map((c) => ({ ...c })) };
    });
  }

  protected addChoice(): void { this.m.choices = [...this.m.choices, { text: '', textEn: '' }]; }
  protected removeChoice(i: number): void { this.m.choices = this.m.choices.filter((_, x) => x !== i); }
  protected drop(e: CdkDragDrop<ChoiceItem[]>): void {
    const list = [...this.m.choices];
    moveItemInArray(list, e.previousIndex, e.currentIndex);
    this.m.choices = list;
  }

  protected save(): void {
    this.saving.set(true);
    const call = this.data.id ? this.api.updateChoiceList(this.data.id, this.m) : this.api.createChoiceList(this.m);
    call.subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
