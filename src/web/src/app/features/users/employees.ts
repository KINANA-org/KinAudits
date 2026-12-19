import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MAT_DIALOG_DATA, MatDialog, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatMenuModule } from '@angular/material/menu';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSlideToggleModule } from '@angular/material/slide-toggle';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Observable, Subject, debounceTime, finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { ResetPasswordDialog } from './reset-password-dialog';
import { EmployeeListItem, EmployeeRequest, RoleOption, UsersService } from './users.service';

/** Employees: internal logins (legacy Admin/Employee/*, MD-200..211). */
@Component({
  selector: 'ra-employees',
  imports: [
    FormsModule, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatTooltipModule, MatProgressBarModule, MatMenuModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.employees' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <button mat-flat-button (click)="edit()"><mat-icon>person_add</mat-icon>{{ 'common.add' | translate }}</button>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'users.searchEmployees' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.role' | translate }}</mat-label>
          <mat-select [ngModel]="roleId()" (ngModelChange)="roleId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (r of roles(); track r.id) { <mat-option [value]="r.id">{{ roleLabel(r) }}</mat-option> }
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
              <th mat-header-cell *matHeaderCellDef>{{ 'users.name' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <a class="link" (click)="edit(r)">{{ r.name }}</a>
                @if (r.isSelf) { <span class="you">{{ 'users.you' | translate }}</span> }
              </td>
            </ng-container>
            <ng-container matColumnDef="userName">
              <th mat-header-cell *matHeaderCellDef>{{ 'login.userName' | translate }}</th>
              <td mat-cell *matCellDef="let r" dir="ltr" class="mono">{{ r.userName }}</td>
            </ng-container>
            <ng-container matColumnDef="roles">
              <th mat-header-cell *matHeaderCellDef>{{ 'users.roles' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                @for (role of r.roles; track role) { <span class="role-chip">{{ roleName(role) }}</span> }
                @empty { <span class="muted small">{{ 'users.noRoles' | translate }}</span> }
              </td>
            </ng-container>
            <ng-container matColumnDef="visits">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.visits' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.visits }}</td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r"><span class="status-chip" [class.off]="!r.isActive">{{ (r.isActive ? 'common.active' : 'common.inactive') | translate }}</span></td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <button mat-icon-button [matMenuTriggerFor]="menu" [matMenuTriggerData]="{ r: r }"><mat-icon>more_vert</mat-icon></button>
              </td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols" [class.inactive]="!r.isActive"></tr>
            <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="cols.length">{{ 'common.noData' | translate }}</td></tr>
          </table>
        </div>
      </section>
    </div>

    <mat-menu #menu="matMenu">
      <ng-template matMenuContent let-r="r">
        <button mat-menu-item (click)="edit(r)"><mat-icon>edit</mat-icon>{{ 'common.edit' | translate }}</button>
        <button mat-menu-item (click)="reset(r)"><mat-icon>key</mat-icon>{{ 'users.resetPassword' | translate }}</button>
        <button mat-menu-item (click)="toggle(r)" [disabled]="r.isSelf && r.isActive">
          <mat-icon>{{ r.isActive ? 'pause_circle' : 'play_circle' }}</mat-icon>{{ (r.isActive ? 'master.freeze' : 'master.activate') | translate }}
        </button>
        <button mat-menu-item (click)="remove(r)" [disabled]="r.isSelf || r.visits > 0">
          <mat-icon>delete</mat-icon>{{ (r.visits > 0 ? 'users.cannotDeleteVisited' : 'common.delete') | translate }}
        </button>
      </ng-template>
    </mat-menu>
  `,
  styles: `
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
    .mono { font-family: ui-monospace, monospace; font-size: 13px; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
    .you { margin-inline-start: 8px; font-size: 11px; padding: 1px 8px; border-radius: 999px; background: var(--mat-sys-tertiary-container); color: var(--mat-sys-on-tertiary-container); }
    .role-chip { display: inline-block; margin: 2px; padding: 2px 10px; border-radius: 999px; font-size: 12px;
      background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
  `,
})
export class Employees {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(UsersService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly cols = ['name', 'userName', 'roles', 'visits', 'status', 'actions'];
  protected readonly rows = signal<EmployeeListItem[]>([]);
  protected readonly roles = signal<RoleOption[]>([]);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly roleId = signal<string | null>(null);
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ search: this.search(), roleId: this.roleId(), status: this.status(), n: this.reload() }));

  constructor() {
    this.api.roles().subscribe((r) => this.roles.set(r));
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.employees(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected roleLabel(r: RoleOption): string {
    return this.lang.lang() === 'ar' && r.displayName ? r.displayName : r.name;
  }

  protected roleName(name: string): string {
    const r = this.roles().find((x) => x.name === name);
    return r ? this.roleLabel(r) : name;
  }

  protected edit(r?: EmployeeListItem): void {
    this.dialog.open(EmployeeDialog, { data: { id: r?.employeeId ?? null, roles: this.roles(), isSelf: r?.isSelf ?? false }, width: '720px', maxWidth: '96vw' })
      .afterClosed().subscribe((saved) => {
        if (!saved) return;
        this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
        this.reload.update((n) => n + 1);
      });
  }

  protected reset(r: EmployeeListItem): void {
    this.dialog.open(ResetPasswordDialog, { data: { kind: 'employees', id: r.employeeId, name: r.name, userName: r.userName } })
      .afterClosed().subscribe((ok) => ok && this.snack.open(this.t.instant('users.passwordReset'), undefined, { duration: 3000 }));
  }

  protected toggle(r: EmployeeListItem): void {
    if (r.isActive && !confirm(this.t.instant('users.confirmFreeze'))) return;
    this.api.setActive('employees', r.employeeId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: EmployeeListItem): void {
    if (!confirm(this.t.instant('users.confirmDelete', { name: r.name }))) return;
    this.api.remove('employees', r.employeeId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}

interface EmployeeDialogData { id: number | null; roles: RoleOption[]; isSelf: boolean }

/** Add / update employee (legacy AddEmployee.aspx + UpdateEmployee.aspx). */
@Component({
  selector: 'ra-employee-dialog',
  imports: [
    FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatButtonModule, MatCheckboxModule,
    MatSlideToggleModule, MatProgressBarModule,
  ],
  template: `
    <h2 mat-dialog-title>{{ (data.id ? 'users.editEmployee' : 'users.addEmployee') | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      <h3 class="section">{{ 'users.login' | translate }}</h3>
      <div class="grid">
        <mat-form-field>
          <mat-label>{{ 'login.userName' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.userName" [readonly]="!!data.id" required maxlength="15" dir="ltr" autocomplete="off" />
          @if (err()['userName']) { <mat-hint class="err">{{ err()['userName'] }}</mat-hint> }
          @else if (data.id) { <mat-hint>{{ 'users.userNameReadOnly' | translate }}</mat-hint> }
          @else { <mat-hint>{{ 'users.userNameRule' | translate }}</mat-hint> }
        </mat-form-field>
        @if (!data.id) {
          <span></span>
          <mat-form-field>
            <mat-label>{{ 'login.password' | translate }}</mat-label>
            <input matInput type="password" [(ngModel)]="m.password" required autocomplete="new-password" dir="ltr" />
            @if (err()['password']) { <mat-hint class="err">{{ err()['password'] }}</mat-hint> }
            @else { <mat-hint>{{ 'account.rule' | translate }}</mat-hint> }
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'account.confirm' | translate }}</mat-label>
            <input matInput type="password" [(ngModel)]="m.confirmPassword" required autocomplete="new-password" dir="ltr" />
            @if (err()['confirmPassword']) { <mat-hint class="err">{{ err()['confirmPassword'] }}</mat-hint> }
          </mat-form-field>
        }
      </div>

      <h3 class="section">{{ 'users.roles' | translate }}</h3>
      <div class="roles">
        @for (r of data.roles; track r.id) {
          <mat-checkbox [checked]="m.roleIds.includes(r.id)" (change)="toggleRole(r.id, $event.checked)">{{ roleLabel(r) }}</mat-checkbox>
        }
      </div>
      @if (err()['roleIds']) { <p class="err small">{{ err()['roleIds'] }}</p> }
      @if (!m.roleIds.length) { <p class="muted small">{{ 'users.noRolesHint' | translate }}</p> }

      <h3 class="section">{{ 'users.details' | translate }}</h3>
      <div class="grid">
        <mat-form-field class="full">
          <mat-label>{{ 'users.name' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.name" required maxlength="255" />
          @if (err()['name']) { <mat-hint class="err">{{ err()['name'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.mobile1' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.mobile1" maxlength="11" inputmode="numeric" dir="ltr" />
          @if (err()['mobile1']) { <mat-hint class="err">{{ err()['mobile1'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.mobile2' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.mobile2" maxlength="11" inputmode="numeric" dir="ltr" />
          @if (err()['mobile2']) { <mat-hint class="err">{{ err()['mobile2'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.email' | translate }}</mat-label>
          <input matInput type="email" [(ngModel)]="m.email" maxlength="255" dir="ltr" />
          @if (err()['email']) { <mat-hint class="err">{{ err()['email'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.jobTitle' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.jobTitle" maxlength="255" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.hiringDate' | translate }}</mat-label>
          <input matInput type="date" [(ngModel)]="m.hiringDate" />
          @if (!data.id) { <mat-hint>{{ 'users.hiringDateHint' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.address' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.address" maxlength="255" />
        </mat-form-field>
        <mat-form-field class="full">
          <mat-label>{{ 'master.remarks' | translate }}</mat-label>
          <textarea matInput [(ngModel)]="m.remarks" maxlength="255" rows="2"></textarea>
        </mat-form-field>
        @if (data.id) {
          <mat-slide-toggle [(ngModel)]="m.isActive" [disabled]="data.isSelf">{{ 'common.active' | translate }}</mat-slide-toggle>
        }
      </div>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || loading()">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .section { margin: 16px 0 8px; font-size: 14px; font-weight: 600; color: var(--mat-sys-primary); }
    .section:first-of-type { margin-top: 0; }
    .roles { display: flex; flex-wrap: wrap; gap: 4px 16px; }
    .err { color: var(--mat-sys-error); }
    .small { font-size: 12px; }
  `,
})
export class EmployeeDialog {
  protected readonly data = inject<EmployeeDialogData>(MAT_DIALOG_DATA);
  private readonly ref = inject(MatDialogRef<EmployeeDialog>);
  private readonly api = inject(UsersService);
  private readonly lang = inject(LanguageService);
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected m: EmployeeRequest = {
    userName: '', password: '', confirmPassword: '', name: '', roleIds: [], isActive: true,
    address: '', mobile1: '', mobile2: '', email: '', jobTitle: '', hiringDate: '', remarks: '',
  };

  constructor() {
    if (!this.data.id) return;
    this.loading.set(true);
    this.api.employee(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((e) => {
      this.m = {
        userName: e.userName, name: e.name, roleIds: [...e.roleIds], isActive: e.isActive, address: e.address ?? '',
        mobile1: e.mobile1 ?? '', mobile2: e.mobile2 ?? '', email: e.email ?? '', jobTitle: e.jobTitle ?? '',
        hiringDate: e.hiringDate ?? '', remarks: e.remarks ?? '',
      };
    });
  }

  protected roleLabel(r: RoleOption): string {
    return this.lang.lang() === 'ar' && r.displayName ? r.displayName : r.name;
  }

  protected toggleRole(id: string, on: boolean): void {
    this.m.roleIds = on ? [...this.m.roleIds, id] : this.m.roleIds.filter((x) => x !== id);
  }

  protected save(): void {
    const body: EmployeeRequest = { ...this.m, hiringDate: this.m.hiringDate || null };
    this.saving.set(true);
    const call: Observable<unknown> = this.data.id ? this.api.updateEmployee(this.data.id, body) : this.api.createEmployee(body);
    call.subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
