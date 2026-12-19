import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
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
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Observable, Subject, debounceTime, finalize } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { ResetPasswordDialog } from './reset-password-dialog';
import { CustomerUserListItem, CustomerUserRequest, UsersService } from './users.service';

/** Customer users: client-portal logins (legacy Admin/CustomerUser/*, MD-190..198). */
@Component({
  selector: 'ra-customer-users',
  imports: [
    FormsModule, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatProgressBarModule, MatMenuModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.customerUsers' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <button mat-flat-button (click)="edit()"><mat-icon>person_add</mat-icon>{{ 'common.add' | translate }}</button>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'users.searchCustomerUsers' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.customer' | translate }}</mat-label>
          <mat-select [ngModel]="customerId()" (ngModelChange)="customerId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (c of customers(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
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
              <th mat-header-cell *matHeaderCellDef>{{ 'users.fullName' | translate }}</th>
              <td mat-cell *matCellDef="let r"><a class="link" (click)="edit(r)">{{ r.fullName }}</a></td>
            </ng-container>
            <ng-container matColumnDef="customer">
              <th mat-header-cell *matHeaderCellDef>{{ 'users.customer' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.customerName }}</td>
            </ng-container>
            <ng-container matColumnDef="userName">
              <th mat-header-cell *matHeaderCellDef>{{ 'login.userName' | translate }}</th>
              <td mat-cell *matCellDef="let r" dir="ltr" class="mono">{{ r.userName }}</td>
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
        <button mat-menu-item (click)="toggle(r)">
          <mat-icon>{{ r.isActive ? 'pause_circle' : 'play_circle' }}</mat-icon>{{ (r.isActive ? 'master.freeze' : 'master.activate') | translate }}
        </button>
        <button mat-menu-item (click)="remove(r)"><mat-icon>delete</mat-icon>{{ 'common.delete' | translate }}</button>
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
    .mono { font-family: ui-monospace, monospace; font-size: 13px; }
    .link { color: var(--mat-sys-primary); cursor: pointer; font-weight: 500; }
  `,
})
export class CustomerUsers {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(UsersService);
  private readonly master = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly cols = ['name', 'customer', 'userName', 'status', 'actions'];
  protected readonly rows = signal<CustomerUserListItem[]>([]);
  protected readonly customers = signal<LookupItem[]>([]);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly customerId = signal<number | null>(null);
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ search: this.search(), customerId: this.customerId(), status: this.status(), n: this.reload() }));

  constructor() {
    this.master.lookup('customers', null, true).subscribe((c) => this.customers.set(c));
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.customerUsers(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected edit(r?: CustomerUserListItem): void {
    this.dialog.open(CustomerUserDialog, {
      data: { id: r?.customerUserId ?? null, customers: this.customers(), customerId: r ? null : this.customerId() },
      width: '720px', maxWidth: '96vw',
    }).afterClosed().subscribe((saved) => {
      if (!saved) return;
      this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }

  protected reset(r: CustomerUserListItem): void {
    this.dialog.open(ResetPasswordDialog, { data: { kind: 'customer-users', id: r.customerUserId, name: r.fullName, userName: r.userName } })
      .afterClosed().subscribe((ok) => ok && this.snack.open(this.t.instant('users.passwordReset'), undefined, { duration: 3000 }));
  }

  protected toggle(r: CustomerUserListItem): void {
    if (r.isActive && !confirm(this.t.instant('users.confirmFreeze'))) return;
    this.api.setActive('customer-users', r.customerUserId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: CustomerUserListItem): void {
    if (!confirm(this.t.instant('users.confirmDelete', { name: r.fullName }))) return;
    this.api.remove('customer-users', r.customerUserId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}

interface CustomerUserDialogData { id: number | null; customers: LookupItem[]; customerId: number | null }

/** Add / update customer user (legacy AddCustomerUser.aspx + UpdateCustomerUser.aspx). */
@Component({
  selector: 'ra-customer-user-dialog',
  imports: [FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule, MatSlideToggleModule, MatProgressBarModule],
  template: `
    <h2 mat-dialog-title>{{ (data.id ? 'users.editCustomerUser' : 'users.addCustomerUser') | translate }}</h2>
    @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
    <mat-dialog-content>
      <div class="grid">
        <mat-form-field class="full">
          <mat-label>{{ 'users.customer' | translate }}</mat-label>
          <mat-select [(ngModel)]="m.customerId" required>
            @for (c of data.customers; track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
          </mat-select>
          @if (err()['customerId']) { <mat-hint class="err">{{ err()['customerId'] }}</mat-hint> }
          @else if (data.id) { <mat-hint>{{ 'users.customerChangeHint' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'login.userName' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.userName" [readonly]="!!data.id" required maxlength="15" dir="ltr" autocomplete="off" />
          @if (err()['userName']) { <mat-hint class="err">{{ err()['userName'] }}</mat-hint> }
          @else if (data.id) { <mat-hint>{{ 'users.userNameReadOnly' | translate }}</mat-hint> }
          @else { <mat-hint>{{ 'users.userNameRule' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.fullName' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.fullName" required maxlength="255" />
          @if (err()['fullName']) { <mat-hint class="err">{{ err()['fullName'] }}</mat-hint> }
        </mat-form-field>
        @if (!data.id) {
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
        <mat-form-field>
          <mat-label>{{ 'users.mobile1' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.mobile1" required maxlength="11" inputmode="numeric" dir="ltr" />
          @if (err()['mobile1']) { <mat-hint class="err">{{ err()['mobile1'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.mobile2' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.mobile2" maxlength="11" inputmode="numeric" dir="ltr" />
          @if (err()['mobile2']) { <mat-hint class="err">{{ err()['mobile2'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.email' | translate }}</mat-label>
          <input matInput type="email" [(ngModel)]="m.email" required maxlength="255" dir="ltr" />
          @if (err()['email']) { <mat-hint class="err">{{ err()['email'] }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'users.jobTitle' | translate }}</mat-label>
          <input matInput [(ngModel)]="m.jobTitle" maxlength="255" />
        </mat-form-field>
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
    .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 4px 16px; }
    .grid .full { grid-column: 1 / -1; }
    .err { color: var(--mat-sys-error); }
  `,
})
export class CustomerUserDialog {
  protected readonly data = inject<CustomerUserDialogData>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  private readonly ref = inject(MatDialogRef<CustomerUserDialog>);
  private readonly api = inject(UsersService);
  protected readonly loading = signal(false);
  protected readonly saving = signal(false);
  protected readonly err = signal<Record<string, string>>({});
  protected m: CustomerUserRequest = {
    customerId: this.data.customerId, userName: '', password: '', confirmPassword: '', fullName: '', mobile1: '', mobile2: '',
    email: '', jobTitle: '', remarks: '', isActive: true,
  };

  constructor() {
    if (!this.data.id) return;
    this.loading.set(true);
    this.api.customerUser(this.data.id).pipe(finalize(() => this.loading.set(false))).subscribe((c) => {
      this.m = {
        customerId: c.customerId, userName: c.userName, fullName: c.fullName, mobile1: c.mobile1, mobile2: c.mobile2 ?? '',
        email: c.email, jobTitle: c.jobTitle ?? '', remarks: c.remarks ?? '', isActive: c.isActive,
      };
    });
  }

  protected save(): void {
    this.saving.set(true);
    const call: Observable<unknown> = this.data.id ? this.api.updateCustomerUser(this.data.id, this.m) : this.api.createCustomerUser(this.m);
    call.subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.err.set(fieldErrors(e)); },
    });
  }
}
