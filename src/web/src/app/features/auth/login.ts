import { HttpErrorResponse } from '@angular/common/http';
import { Component, inject, input, signal } from '@angular/core';
import { FormBuilder, ReactiveFormsModule, Validators } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { Router } from '@angular/router';
import { TranslatePipe } from '@ngx-translate/core';
import { AuthService } from '../../core/auth/auth.service';
import { LanguageService } from '../../core/i18n/language.service';

@Component({
  selector: 'ra-login',
  imports: [ReactiveFormsModule, TranslatePipe, MatFormFieldModule, MatInputModule, MatButtonModule, MatIconModule, MatProgressBarModule],
  template: `
    <div class="login" [dir]="lang.dir()">
      <section class="hero">
        <div class="hero-inner">
          <div class="logo"><mat-icon>fact_check</mat-icon></div>
          <h1>{{ 'app.name' | translate }}</h1>
          <p>{{ 'login.hero' | translate }}</p>
          <ul>
            <li><mat-icon>storefront</mat-icon>{{ 'login.point1' | translate }}</li>
            <li><mat-icon>insights</mat-icon>{{ 'login.point2' | translate }}</li>
            <li><mat-icon>assessment</mat-icon>{{ 'login.point3' | translate }}</li>
          </ul>
        </div>
      </section>
      <section class="panel">
        <button mat-button class="lang" (click)="lang.toggle()"><mat-icon>translate</mat-icon>{{ lang.lang() === 'ar' ? 'English' : 'العربية' }}</button>
        <form [formGroup]="form" (ngSubmit)="submit()" class="card">
          @if (busy()) { <mat-progress-bar mode="indeterminate" class="bar" /> }
          <h2>{{ 'login.title' | translate }}</h2>
          <p class="muted">{{ 'login.subtitle' | translate }}</p>
          <mat-form-field>
            <mat-label>{{ 'login.userName' | translate }}</mat-label>
            <input matInput formControlName="userName" autocomplete="username" />
            <mat-icon matPrefix>person</mat-icon>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'login.password' | translate }}</mat-label>
            <input matInput [type]="showPwd() ? 'text' : 'password'" formControlName="password" autocomplete="current-password" />
            <mat-icon matPrefix>lock</mat-icon>
            <button mat-icon-button matSuffix type="button" (click)="showPwd.set(!showPwd())">
              <mat-icon>{{ showPwd() ? 'visibility_off' : 'visibility' }}</mat-icon>
            </button>
          </mat-form-field>
          @if (error()) { <div class="error"><mat-icon>error</mat-icon>{{ error() }}</div> }
          <button mat-flat-button type="submit" [disabled]="form.invalid || busy()">{{ 'login.submit' | translate }}</button>
        </form>
      </section>
    </div>
  `,
  styles: `
    .login { min-height: 100vh; display: grid; grid-template-columns: 1.1fr 1fr; }
    .hero { background: linear-gradient(135deg, var(--mat-sys-primary), var(--mat-sys-tertiary));
            color: var(--mat-sys-on-primary); display: grid; place-items: center; padding: 48px; }
    .hero-inner { max-width: 460px; }
    .hero h1 { font: var(--mat-sys-display-small); font-weight: 700; margin: 16px 0 8px; }
    .hero p { font: var(--mat-sys-title-medium); opacity: .9; }
    .hero ul { list-style: none; padding: 0; margin-top: 32px; display: grid; gap: 14px; }
    .hero li { display: flex; gap: 12px; align-items: center; font: var(--mat-sys-body-large); }
    .logo { width: 56px; height: 56px; border-radius: 16px; display: grid; place-items: center; background: rgba(255,255,255,.18); }
    .panel { display: grid; place-items: center; padding: 32px; position: relative; }
    .lang { position: absolute; top: 16px; inset-inline-end: 16px; }
    form.card { width: min(400px, 100%); display: grid; gap: 8px; padding: 32px; position: relative; overflow: hidden; }
    form h2 { font: var(--mat-sys-headline-small); margin: 0; }
    .bar { position: absolute; top: 0; left: 0; right: 0; }
    .error { display: flex; gap: 8px; align-items: center; color: var(--mat-sys-error); font: var(--mat-sys-body-medium); }
    button[type=submit] { height: 48px; margin-top: 8px; }
    @media (max-width: 860px) { .login { grid-template-columns: 1fr; } .hero { display: none; } }
  `,
})
export class Login {
  readonly returnUrl = input<string>();
  readonly lang = inject(LanguageService);
  private readonly auth = inject(AuthService);
  private readonly router = inject(Router);

  readonly busy = signal(false);
  readonly error = signal<string | null>(null);
  readonly showPwd = signal(false);
  readonly form = inject(FormBuilder).nonNullable.group({
    userName: ['', Validators.required],
    password: ['', Validators.required],
  });

  submit(): void {
    if (this.form.invalid) return;
    this.busy.set(true);
    this.error.set(null);
    const { userName, password } = this.form.getRawValue();
    this.auth.login(userName, password).subscribe({
      next: () => this.router.navigateByUrl(this.returnUrl() || this.auth.homeUrl()),
      error: (e: HttpErrorResponse) => {
        this.error.set(e.error?.title ?? 'Login failed');
        this.busy.set(false);
      },
    });
  }
}
