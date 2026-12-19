import { BreakpointObserver } from '@angular/cdk/layout';
import { Component, computed, inject } from '@angular/core';
import { toSignal } from '@angular/core/rxjs-interop';
import { MatButtonModule } from '@angular/material/button';
import { MatExpansionModule } from '@angular/material/expansion';
import { MatIconModule } from '@angular/material/icon';
import { MatListModule } from '@angular/material/list';
import { MatMenuModule } from '@angular/material/menu';
import { MatSidenavModule } from '@angular/material/sidenav';
import { MatToolbarModule } from '@angular/material/toolbar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { RouterLink, RouterLinkActive, RouterOutlet } from '@angular/router';
import { TranslatePipe } from '@ngx-translate/core';
import { map } from 'rxjs';
import { AuthService } from '../core/auth/auth.service';
import { LanguageService } from '../core/i18n/language.service';
import { NAVIGATION, NavItem } from './navigation';

@Component({
  selector: 'ra-shell',
  imports: [
    RouterOutlet, RouterLink, RouterLinkActive, TranslatePipe,
    MatSidenavModule, MatToolbarModule, MatListModule, MatIconModule, MatButtonModule,
    MatMenuModule, MatTooltipModule, MatExpansionModule,
  ],
  template: `
    <mat-sidenav-container class="shell" [dir]="lang.dir()">
      <mat-sidenav #drawer [mode]="isMobile() ? 'over' : 'side'" [opened]="!isMobile()" class="sidenav">
        <div class="brand">
          <div class="logo"><mat-icon>fact_check</mat-icon></div>
          <div>
            <div class="brand-name">{{ 'app.name' | translate }}</div>
            <div class="brand-sub">{{ 'app.tagline' | translate }}</div>
          </div>
        </div>
        <nav>
          @for (item of nav(); track item.label) {
            @if (item.children) {
              <div class="group-label"><mat-icon>{{ item.icon }}</mat-icon>{{ item.label | translate }}</div>
              @for (child of item.children; track child.route) {
                <a class="nav-link child" [routerLink]="child.route" routerLinkActive="active"
                   (click)="isMobile() && drawer.close()">
                  <mat-icon>{{ child.icon }}</mat-icon><span>{{ child.label | translate }}</span>
                </a>
              }
            } @else {
              <a class="nav-link" [routerLink]="item.route" routerLinkActive="active"
                 [routerLinkActiveOptions]="{ exact: true }" (click)="isMobile() && drawer.close()">
                <mat-icon>{{ item.icon }}</mat-icon><span>{{ item.label | translate }}</span>
              </a>
            }
          }
        </nav>
      </mat-sidenav>

      <mat-sidenav-content>
        <mat-toolbar class="topbar">
          <button mat-icon-button (click)="drawer.toggle()" [attr.aria-label]="'common.menu' | translate"><mat-icon>menu</mat-icon></button>
          <span class="spacer"></span>
          <button mat-icon-button (click)="lang.toggleTheme()" [matTooltip]="'common.theme' | translate">
            <mat-icon>{{ lang.dark() ? 'light_mode' : 'dark_mode' }}</mat-icon>
          </button>
          <button mat-button (click)="lang.toggle()"><mat-icon>translate</mat-icon>{{ lang.lang() === 'ar' ? 'English' : 'العربية' }}</button>
          <button mat-button [matMenuTriggerFor]="userMenu" class="user-btn">
            <span class="avatar">{{ initials() }}</span>
            <span class="user-name">{{ displayName() }}</span>
          </button>
          <mat-menu #userMenu="matMenu">
            <a mat-menu-item routerLink="/account"><mat-icon>key</mat-icon>{{ 'nav.changePassword' | translate }}</a>
            <button mat-menu-item (click)="auth.logout()"><mat-icon>logout</mat-icon>{{ 'nav.logout' | translate }}</button>
          </mat-menu>
        </mat-toolbar>
        <main><router-outlet /></main>
      </mat-sidenav-content>
    </mat-sidenav-container>
  `,
  styles: `
    .shell { height: 100vh; }
    .sidenav { width: 272px; border: 0; background: var(--mat-sys-surface-container); padding: 12px 10px; }
    .brand { display: flex; gap: 12px; align-items: center; padding: 8px 10px 18px; }
    .logo { width: 40px; height: 40px; border-radius: 12px; display: grid; place-items: center;
            background: var(--mat-sys-primary); color: var(--mat-sys-on-primary); }
    .brand-name { font: var(--mat-sys-title-medium); font-weight: 700; }
    .brand-sub { font: var(--mat-sys-label-small); color: var(--mat-sys-on-surface-variant); }
    .group-label { display: flex; align-items: center; gap: 8px; margin: 14px 12px 4px;
                   font: var(--mat-sys-label-medium); color: var(--mat-sys-on-surface-variant); text-transform: uppercase;
                   mat-icon { font-size: 18px; width: 18px; height: 18px; } }
    .nav-link { display: flex; align-items: center; gap: 12px; padding: 9px 14px; margin: 2px 0; border-radius: 999px;
                color: var(--mat-sys-on-surface); text-decoration: none; font: var(--mat-sys-label-large); }
    .nav-link.child { padding-inline-start: 24px; }
    .nav-link:hover { background: var(--mat-sys-surface-container-highest); }
    .nav-link.active { background: var(--mat-sys-secondary-container); color: var(--mat-sys-on-secondary-container); }
    .topbar { position: sticky; top: 0; z-index: 2; background: color-mix(in srgb, var(--ra-bg) 85%, transparent);
              backdrop-filter: blur(8px); gap: 4px; }
    .avatar { display: inline-grid; place-items: center; width: 30px; height: 30px; border-radius: 50%;
              background: var(--mat-sys-tertiary-container); color: var(--mat-sys-on-tertiary-container);
              font: var(--mat-sys-label-medium); margin-inline-end: 8px; }
    @media (max-width: 700px) { .user-name { display: none; } }
  `,
})
export class Shell {
  readonly auth = inject(AuthService);
  readonly lang = inject(LanguageService);
  readonly isMobile = toSignal(inject(BreakpointObserver).observe('(max-width: 960px)').pipe(map((r) => r.matches)), { initialValue: false });

  readonly nav = computed(() => filterNav(NAVIGATION, (roles) => this.auth.hasAnyRole(...roles)));
  readonly displayName = computed(() => {
    const u = this.auth.user();
    return u?.employeeName ?? u?.customerName ?? u?.userName ?? '';
  });
  readonly initials = computed(() => this.displayName().trim().split(/\s+/).slice(0, 2).map((p) => p[0]).join('').toUpperCase());
}

function filterNav(items: NavItem[], allowed: (roles: string[]) => boolean): NavItem[] {
  return items
    .filter((i) => allowed(i.roles))
    .map((i) => (i.children ? { ...i, children: i.children.filter((c) => allowed(c.roles)) } : i))
    .filter((i) => !i.children || i.children.length > 0);
}
