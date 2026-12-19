import { Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MAT_DIALOG_DATA, MatDialogModule, MatDialogRef } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { TranslatePipe } from '@ngx-translate/core';
import { fieldErrors } from '../../core/api/error.interceptor';
import { UserKind, UsersService } from './users.service';

export interface ResetPasswordData { kind: UserKind; id: number; name: string; userName?: string | null }

/** Admin password reset (MD-196 / MD-210). Also unlocks the account and ends its sessions. */
@Component({
  selector: 'ra-reset-password-dialog',
  imports: [FormsModule, TranslatePipe, MatDialogModule, MatFormFieldModule, MatInputModule, MatButtonModule],
  template: `
    <h2 mat-dialog-title>{{ 'users.resetPassword' | translate }}</h2>
    <mat-dialog-content>
      <p class="muted">{{ data.name }} @if (data.userName) { · <span dir="ltr">{{ data.userName }}</span> }</p>
      <div class="form-grid one">
        <mat-form-field>
          <mat-label>{{ 'account.new' | translate }}</mat-label>
          <input matInput type="password" [(ngModel)]="password" autocomplete="new-password" dir="ltr" />
          @if (errors()['password']) { <mat-hint class="err">{{ errors()['password'] }}</mat-hint> }
          @else { <mat-hint>{{ 'account.rule' | translate }}</mat-hint> }
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'account.confirm' | translate }}</mat-label>
          <input matInput type="password" [(ngModel)]="confirm" autocomplete="new-password" dir="ltr" />
          @if (errors()['confirmPassword']) { <mat-hint class="err">{{ errors()['confirmPassword'] }}</mat-hint> }
        </mat-form-field>
      </div>
      <p class="muted small">{{ 'users.resetNote' | translate }}</p>
    </mat-dialog-content>
    <mat-dialog-actions align="end">
      <button mat-button mat-dialog-close>{{ 'common.cancel' | translate }}</button>
      <button mat-flat-button (click)="save()" [disabled]="saving() || !password || !confirm">{{ 'common.save' | translate }}</button>
    </mat-dialog-actions>
  `,
  styles: `
    .form-grid.one { display: grid; gap: 8px; min-width: min(360px, 80vw); }
    .small { font-size: 12px; }
    .err { color: var(--mat-sys-error); }
  `,
})
export class ResetPasswordDialog {
  protected readonly data = inject<ResetPasswordData>(MAT_DIALOG_DATA);
  private readonly ref = inject(MatDialogRef<ResetPasswordDialog>);
  private readonly api = inject(UsersService);
  protected password = '';
  protected confirm = '';
  protected readonly saving = signal(false);
  protected readonly errors = signal<Record<string, string>>({});

  protected save(): void {
    this.saving.set(true);
    this.api.resetPassword(this.data.kind, this.data.id, this.password, this.confirm).subscribe({
      next: () => this.ref.close(true),
      error: (e) => { this.saving.set(false); this.errors.set(fieldErrors(e)); },
    });
  }
}
