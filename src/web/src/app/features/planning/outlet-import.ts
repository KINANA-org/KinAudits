import { HttpClient } from '@angular/common/http';
import { Component, inject, signal } from '@angular/core';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';

interface ImportIssue { rowNumber: number; name?: string | null; district?: string | null; problems: string[] }
interface ImportResult { totalRows: number; validRows: number; imported: number; issues: ImportIssue[]; issuesFileBase64?: string | null }

const XLSX = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/** Excel outlet import (legacy Excel/outletimport.aspx, MD-174/175): check first, then import the valid rows. */
@Component({
  selector: 'ra-outlet-import',
  imports: [TranslatePipe, MatButtonModule, MatIconModule, MatProgressBarModule, MatTableModule],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.outletImport' | translate }}</h1>
          <p class="muted">{{ 'import.intro' | translate }}</p>
        </div>
        <button mat-stroked-button (click)="template()"><mat-icon>download</mat-icon>{{ 'import.template' | translate }}</button>
      </header>

      <section class="card step">
        <ol class="rules">
          <li>{{ 'import.rule1' | translate }}</li>
          <li>{{ 'import.rule2' | translate }}</li>
          <li>{{ 'import.rule3' | translate }}</li>
          <li>{{ 'import.rule4' | translate }}</li>
        </ol>
        <div class="pick">
          <input #picker type="file" accept=".xlsx" hidden (change)="pick(picker)" />
          <button mat-flat-button (click)="picker.click()" [disabled]="busy()"><mat-icon>upload_file</mat-icon>{{ 'import.choose' | translate }}</button>
          <span class="file">{{ file()?.name ?? ('import.noFile' | translate) }}</span>
        </div>
        @if (error()) { <p class="error">{{ error() }}</p> }
        @if (busy()) { <mat-progress-bar mode="indeterminate" /> }
      </section>

      @if (result(); as r) {
        <section class="card summary">
          <div class="stat"><b>{{ r.totalRows }}</b><span>{{ 'import.rows' | translate }}</span></div>
          <div class="stat ok"><b>{{ r.imported || r.validRows }}</b><span>{{ (r.imported ? 'import.imported' : 'import.valid') | translate }}</span></div>
          <div class="stat bad"><b>{{ r.issues.length }}</b><span>{{ 'import.rejected' | translate }}</span></div>
          <span class="spacer"></span>
          @if (r.issuesFileBase64) {
            <button mat-stroked-button (click)="issuesFile(r)"><mat-icon>download</mat-icon>{{ 'import.issuesFile' | translate }}</button>
          }
          @if (!r.imported && r.validRows > 0) {
            <button mat-flat-button (click)="run(true)" [disabled]="busy()">
              <mat-icon>done_all</mat-icon>{{ 'import.importValid' | translate: { n: r.validRows } }}
            </button>
          }
        </section>

        @if (r.issues.length) {
          <section class="card table-card">
            <div class="table-scroll">
              <table mat-table [dataSource]="r.issues">
                <ng-container matColumnDef="row">
                  <th mat-header-cell *matHeaderCellDef>{{ 'import.row' | translate }}</th>
                  <td mat-cell *matCellDef="let i">{{ i.rowNumber }}</td>
                </ng-container>
                <ng-container matColumnDef="name">
                  <th mat-header-cell *matHeaderCellDef>{{ 'import.outlet' | translate }}</th>
                  <td mat-cell *matCellDef="let i">{{ i.name }}</td>
                </ng-container>
                <ng-container matColumnDef="district">
                  <th mat-header-cell *matHeaderCellDef>{{ 'import.district' | translate }}</th>
                  <td mat-cell *matCellDef="let i">{{ i.district }}</td>
                </ng-container>
                <ng-container matColumnDef="problems">
                  <th mat-header-cell *matHeaderCellDef>{{ 'import.problems' | translate }}</th>
                  <td mat-cell *matCellDef="let i" dir="ltr" class="problems">
                    @for (p of i.problems; track $index) { <div>{{ p }}</div> }
                  </td>
                </ng-container>
                <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
                <tr mat-row *matRowDef="let row; columns: cols"></tr>
              </table>
            </div>
          </section>
        }
      }
    </div>
  `,
  styles: `
    .rules { margin: 0 0 16px; padding-inline-start: 20px; line-height: 1.8; }
    .pick { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
    .file { color: var(--mat-sys-on-surface-variant); }
    .error { color: var(--mat-sys-error); margin: 12px 0 0; }
    .summary { display: flex; align-items: center; gap: 24px; flex-wrap: wrap; }
    .stat { display: flex; flex-direction: column; align-items: center; min-width: 72px; }
    .stat b { font-size: 1.6rem; }
    .stat span { font-size: .8rem; color: var(--mat-sys-on-surface-variant); }
    .stat.ok b { color: #2e7d32; }
    .stat.bad b { color: var(--mat-sys-error); }
    .spacer { flex: 1; }
    .problems { text-align: start; color: var(--mat-sys-error); font-size: .85rem; }
  `,
})
export class OutletImport {
  private readonly http = inject(HttpClient);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly cols = ['row', 'name', 'district', 'problems'];
  protected readonly file = signal<File | null>(null);
  protected readonly result = signal<ImportResult | null>(null);
  protected readonly busy = signal(false);
  protected readonly error = signal<string | null>(null);

  protected pick(input: HTMLInputElement): void {
    const f = input.files?.[0] ?? null;
    input.value = '';
    this.file.set(f);
    this.result.set(null);
    if (f) this.run(false);
  }

  /** commit=false checks the file; commit=true imports its valid rows (the file is checked again on the server). */
  protected run(commit: boolean): void {
    const f = this.file();
    if (!f) return;
    const body = new FormData();
    body.append('file', f);
    this.busy.set(true);
    this.error.set(null);
    this.http.post<ImportResult>('/api/planning/outlet-import', body, { params: { commit } })
      .pipe(finalize(() => this.busy.set(false)))
      .subscribe({
        next: (r) => {
          this.result.set(r);
          if (commit) this.snack.open(this.t.instant('import.done', { n: r.imported }), undefined, { duration: 4000 });
        },
        error: (e) => this.error.set(fieldErrors(e)['file'] ?? this.t.instant('import.failed')),
      });
  }

  protected template(): void {
    this.http.get('/api/planning/outlet-import/template', { responseType: 'blob' })
      .subscribe((b) => this.save(b, 'outlets-import-template.xlsx'));
  }

  protected issuesFile(r: ImportResult): void {
    const bytes = Uint8Array.from(atob(r.issuesFileBase64!), (c) => c.charCodeAt(0));
    this.save(new Blob([bytes], { type: XLSX }), 'outlets-import-issues.xlsx');
  }

  private save(blob: Blob, name: string): void {
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = name;
    a.click();
    URL.revokeObjectURL(url);
  }
}
