import { DatePipe, DecimalPipe } from '@angular/common';
import { Component, computed, effect, inject, input, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatDialog } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatPaginatorModule, PageEvent } from '@angular/material/paginator';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatSortModule, Sort } from '@angular/material/sort';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Subject, debounceTime, finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { MasterForm } from './master-form';
import { EntityMeta, FieldDef, ListQuery, LookupItem, MasterService, Row } from './master.service';

/** Generic list page for /master/:entity (legacy MD-003..MD-012 list behaviour, modernised). */
@Component({
  selector: 'ra-master-list',
  imports: [
    FormsModule, TranslatePipe, DatePipe, DecimalPipe, MatTableModule, MatPaginatorModule, MatSortModule, MatFormFieldModule,
    MatInputModule, MatSelectModule, MatButtonModule, MatButtonToggleModule, MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      @if (notFound()) {
        <div class="card empty">
          <mat-icon>construction</mat-icon>
          <h2>{{ 'pending.title' | translate }}</h2>
          <p>{{ 'pending.body' | translate }}</p>
        </div>
      } @else if (meta(); as m) {
        <header class="page-header">
          <div>
            <h1>{{ lang.pick(m.title, m.titleEn) }}</h1>
            <p class="muted">{{ 'master.total' | translate: { n: total() } }}</p>
          </div>
          @if (m.canCreate) {
            <button mat-flat-button (click)="open(null)"><mat-icon>add</mat-icon>{{ 'common.add' | translate }}</button>
          }
        </header>

        <section class="card filters">
          <mat-form-field class="search">
            <mat-icon matPrefix>search</mat-icon>
            <mat-label>{{ 'common.search' | translate }}</mat-label>
            <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
          </mat-form-field>
          @for (f of filterFields(); track f.name) {
            <mat-form-field>
              <mat-label>{{ lang.pick(f.label, f.labelEn) }}</mat-label>
              <mat-select [ngModel]="filters()[f.name] ?? null" (ngModelChange)="setFilter(f, $event)">
                <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                @for (o of filterOptions()[f.name] ?? []; track o.id) {
                  <mat-option [value]="o.id">{{ lang.pick(o.name, o.nameEn) }}</mat-option>
                }
              </mat-select>
            </mat-form-field>
          }
          @if (m.hasActive) {
            <mat-button-toggle-group [ngModel]="status()" (ngModelChange)="status.set($event); page.set(0)" hideSingleSelectionIndicator>
              <mat-button-toggle value="all">{{ 'common.all' | translate }}</mat-button-toggle>
              <mat-button-toggle value="active">{{ 'common.active' | translate }}</mat-button-toggle>
              <mat-button-toggle value="inactive">{{ 'common.inactive' | translate }}</mat-button-toggle>
            </mat-button-toggle-group>
          }
        </section>

        <section class="card table-card">
          @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
          <div class="table-scroll">
            <table mat-table [dataSource]="rows()" matSort (matSortChange)="onSort($event)">
              @for (f of columns(); track f.name) {
                <ng-container [matColumnDef]="f.name">
                  <th mat-header-cell *matHeaderCellDef mat-sort-header>{{ lang.pick(f.label, f.labelEn) }}</th>
                  <td mat-cell *matCellDef="let r">
                    @switch (f.type) {
                      @case ('Bool') { <mat-icon class="bool">{{ r[f.name] ? 'check_circle' : 'remove' }}</mat-icon> }
                      @case ('Lookup') { {{ lang.pick($any(r[f.name + 'Name']), $any(r[f.name + 'NameEn'])) || '—' }} }
                      @case ('Date') { {{ $any(r[f.name]) | date: 'dd/MM/yyyy' }} }
                      @case ('Number') { {{ $any(r[f.name]) | number: '1.0-3' }} }
                      @default { {{ r[f.name] ?? '—' }} }
                    }
                  </td>
                </ng-container>
              }
              <ng-container matColumnDef="status">
                <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
                <td mat-cell *matCellDef="let r">
                  <span class="status-chip" [class.off]="!r['isActive']">{{ (r['isActive'] ? 'common.active' : 'common.inactive') | translate }}</span>
                </td>
              </ng-container>
              <ng-container matColumnDef="actions">
                <th mat-header-cell *matHeaderCellDef></th>
                <td mat-cell *matCellDef="let r" class="actions">
                  @if (m.canEdit) {
                    <button mat-icon-button (click)="open(id(r))" [matTooltip]="'common.edit' | translate"><mat-icon>edit</mat-icon></button>
                    @if (m.hasActive) {
                      <button mat-icon-button (click)="toggle(r)" [matTooltip]="(r['isActive'] ? 'master.freeze' : 'master.activate') | translate">
                        <mat-icon>{{ r['isActive'] ? 'pause_circle' : 'play_circle' }}</mat-icon>
                      </button>
                    }
                  }
                  @if (m.canDelete) {
                    <button mat-icon-button (click)="remove(r)" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
                  }
                </td>
              </ng-container>
              <tr mat-header-row *matHeaderRowDef="displayed(); sticky: true"></tr>
              <tr mat-row *matRowDef="let r; columns: displayed()" [class.inactive]="m.hasActive && !r['isActive']"></tr>
              <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="displayed().length">{{ 'common.noData' | translate }}</td></tr>
            </table>
          </div>
          <mat-paginator [length]="total()" [pageIndex]="page()" [pageSize]="pageSize()" [pageSizeOptions]="[20, 50, 100]" (page)="onPage($event)" />
        </section>
      }
    </div>
  `,
  styles: `
    .page-header { display: flex; align-items: center; justify-content: space-between; gap: 16px; margin-bottom: 16px; }
    .page-header h1 { margin: 0; }
    .muted { margin: 4px 0 0; opacity: .7; }
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters .search { flex: 1 1 260px; }
    .filters mat-form-field { min-width: 180px; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 330px); }
    table { width: 100%; }
    tr.inactive td { opacity: .55; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .bool { font-size: 20px; }
    .empty { text-align: center; padding: 48px; }
    .empty mat-icon { font-size: 48px; width: 48px; height: 48px; }
  `,
})
export class MasterList {
  /** Route param (component input binding). */
  readonly entity = input.required<string>();

  protected readonly lang = inject(LanguageService);
  private readonly api = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly meta = signal<EntityMeta | undefined>(undefined);
  protected readonly notFound = signal(false);
  protected readonly rows = signal<Row[]>([]);
  protected readonly total = signal(0);
  protected readonly loading = signal(false);
  protected readonly page = signal(0);
  protected readonly pageSize = signal(20); // MD-006
  protected readonly search = signal('');
  protected readonly status = signal<ListQuery['status']>('all'); // MD-003: All by default
  protected readonly sort = signal<Sort | null>(null);
  protected readonly filters = signal<Record<string, unknown>>({});
  protected readonly filterOptions = signal<Partial<Record<string, LookupItem[]>>>({});
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);

  protected readonly columns = computed(() => this.meta()?.fields.filter((f) => f.inList) ?? []);
  protected readonly filterFields = computed(() => this.meta()?.fields.filter((f) => f.filter && f.type === 'Lookup') ?? []);
  protected readonly displayed = computed(() => [
    ...this.columns().map((c) => c.name),
    ...(this.meta()?.hasActive ? ['status'] : []),
    'actions',
  ]);

  constructor() {
    this.search$.pipe(debounceTime(300)).subscribe((s) => { this.search.set(s); this.page.set(0); });

    effect(() => {
      const key = this.entity();
      untracked(() => {
        this.meta.set(undefined);
        this.notFound.set(false);
        this.rows.set([]);
        this.filters.set({});
        this.search.set('');
        this.page.set(0);
        this.api.meta(key).subscribe((m) => {
          if (!m) { this.notFound.set(true); return; }
          this.meta.set(m);
          for (const f of m.fields.filter((x) => x.filter && x.type === 'Lookup' && !x.dependsOn)) this.loadFilterOptions(f, undefined);
        });
      });
    });

    effect(() => {
      const m = this.meta();
      if (!m) return;
      const sort = this.sort();
      const q: ListQuery = {
        page: this.page() + 1, pageSize: this.pageSize(), search: this.search(), status: this.status(), filters: this.filters(),
        sort: sort?.direction ? sort.active : undefined, desc: sort?.direction === 'desc',
      };
      this.reload();
      untracked(() => {
        this.loading.set(true);
        this.api.list(m.key, q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => {
          this.rows.set(r.items);
          this.total.set(r.total);
        });
      });
    });
  }

  protected id(r: Row): number {
    return r[this.meta()!.idField] as number;
  }

  protected setFilter(f: FieldDef, value: unknown): void {
    const next = { ...this.filters(), [f.name]: value };
    // Clear and reload dependent filters (cascade).
    for (const child of this.filterFields().filter((c) => c.dependsOn === f.name)) {
      next[child.name] = null;
      this.loadFilterOptions(child, value);
    }
    this.filters.set(next);
    this.page.set(0);
  }

  private loadFilterOptions(f: FieldDef, parent: unknown): void {
    if (f.dependsOn && (parent === null || parent === undefined)) {
      this.filterOptions.update((o) => ({ ...o, [f.name]: [] }));
      return;
    }
    this.api.lookup(f.lookup!, parent, true).subscribe((items) => this.filterOptions.update((o) => ({ ...o, [f.name]: items })));
  }

  protected onPage(e: PageEvent): void {
    this.pageSize.set(e.pageSize);
    this.page.set(e.pageIndex);
  }

  protected onSort(s: Sort): void {
    this.sort.set(s);
    this.page.set(0);
  }

  protected open(id: number | null): void {
    this.dialog.open(MasterForm, { data: { meta: this.meta()!, id }, direction: this.lang.dir(), maxWidth: '95vw' })
      .afterClosed().subscribe((saved) => {
        if (saved) { this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 }); this.reload.update((n) => n + 1); }
      });
  }

  /** MD-008: freezing an active row asks for confirmation; re-activating does not. */
  protected toggle(r: Row): void {
    const active = !!r['isActive'];
    if (active && !confirm(this.t.instant('master.confirmFreeze'))) return;
    this.api.setActive(this.meta()!.key, this.id(r), !active).subscribe(() => this.reload.update((n) => n + 1));
  }

  /** MD-010: confirm, then hard delete; a referenced row returns 409 with the legacy message. */
  protected remove(r: Row): void {
    if (!confirm(this.t.instant('master.confirmDelete'))) return;
    this.api.delete(this.meta()!.key, this.id(r)).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}
