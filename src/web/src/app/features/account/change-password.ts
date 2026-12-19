import { Component, inject, signal } from '@angular/core';
import { AbstractControl, FormControl, FormGroup, ReactiveFormsModule, ValidationErrors, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSnackBar } from '@angular/material/snack-bar';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { finalize } from 'rxjs';
import { AuthService } from '../../core/auth/auth.service';

const sameAs = (g: AbstractControl): ValidationErrors | null =>
  g.get('newPassword')?.value === g.get('confirm')?.value ? null : { mismatch: true };

/** Change own password (legacy Account/Manage.aspx, MD-227). Password rule MD-190: 6–12 chars, a digit, no spaces. */
@Component({
  selector: 'ra-change-password',
  imports: [ReactiveFormsModule, TranslatePipe, MatFormFieldModule, MatInputModule, MatButtonModule],
  template: `
    <div class="page narrow">
      <h1>{{ 'nav.changePassword' | translate }}</h1>
      <form class="card form-grid" [formGroup]="form" (ngSubmit)="submit()">
        <mat-form-field class="full"><mat-label>{{ 'account.current' | translate }}</mat-label>
          <input matInput type="password" formControlName="currentPassword" autocomplete="current-password" /></mat-form-field>
        <mat-form-field><mat-label>{{ 'account.new' | translate }}</mat-label>
          <input matInput type="password" formControlName="newPassword" autocomplete="new-password" />
          <mat-hint>{{ 'account.rule' | translate }}</mat-hint></mat-form-field>
        <mat-form-field><mat-label>{{ 'account.confirm' | translate }}</mat-label>
          <input matInput type="password" formControlName="confirm" autocomplete="new-password" />
          @if (form.hasError('mismatch')) { <mat-hint class="err">{{ 'account.mismatch' | translate }}</mat-hint> }</mat-form-field>
        @if (error()) { <p class="err full">{{ error() }}</p> }
        <div class="full"><button mat-flat-button [disabled]="busy() || form.invalid">{{ 'common.save' | translate }}</button></div>
      </form>
    </div>
  `,
  styles: `.narrow { max-width: 720px; } .full { grid-column: 1 / -1; } .err { color: var(--mat-sys-error); }`,
})
export class ChangePassword {
  private readonly auth = inject(AuthService);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);
  protected readonly busy = signal(false);
  protected readonly error = signal('');
  protected readonly form = new FormGroup({
    currentPassword: new FormControl('', { nonNullable: true, validators: Validators.required }),
    newPassword: new FormControl('', { nonNullable: true, validators: [Validators.required, Validators.pattern(/^(?=.*\d)\S{6,12}$/)] }),
    confirm: new FormControl('', { nonNullable: true, validators: Validators.required }),
  }, { validators: sameAs });

  protected submit(): void {
    if (this.form.invalid) return;
    this.busy.set(true);
    this.error.set('');
    const v = this.form.getRawValue();
    this.auth.changePassword(v.currentPassword, v.newPassword).pipe(finalize(() => this.busy.set(false))).subscribe({
      next: () => { this.form.reset(); this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 }); },
      error: (e) => this.error.set(e?.error?.title ?? this.t.instant('errors.unexpected')),
    });
  }
}
