import { HttpClient } from '@angular/common/http';
import { Injectable, computed, inject, signal } from '@angular/core';
import { Router } from '@angular/router';
import { Observable, finalize, map, shareReplay, tap } from 'rxjs';

export interface AuthUser {
  userId: string;
  userName: string;
  roles: string[];
  employeeId?: number;
  employeeName?: string;
  customerId?: number;
  customerName?: string;
}

export interface AuthResponse {
  accessToken: string;
  accessTokenExpiresAtUtc: string;
  refreshToken: string;
  user: AuthUser;
}

export const Roles = { Admins: 'Admins', Operator: 'Operator', Client: 'Client', Surveyors: 'Surveyors' } as const;

const REFRESH_KEY = 'ra.rt';

/**
 * Access token lives in memory only; the rotating refresh token is kept in localStorage
 * so a page reload can silently restore the session.
 */
@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly http = inject(HttpClient);
  private readonly router = inject(Router);

  private accessToken: string | null = null;
  private refreshing$: Observable<AuthResponse> | null = null;

  readonly user = signal<AuthUser | null>(null);
  readonly isAuthenticated = computed(() => this.user() !== null);
  readonly isBackOffice = computed(() => this.hasAnyRole(Roles.Admins, Roles.Operator));
  readonly isAdmin = computed(() => this.hasAnyRole(Roles.Admins));
  readonly isClient = computed(() => this.hasAnyRole(Roles.Client) && !this.hasAnyRole(Roles.Admins));

  get token(): string | null {
    return this.accessToken;
  }

  hasAnyRole(...roles: string[]): boolean {
    const mine = this.user()?.roles ?? [];
    return roles.some((r) => mine.includes(r));
  }

  login(userName: string, password: string): Observable<AuthUser> {
    return this.http
      .post<AuthResponse>('/api/auth/login', { userName, password })
      .pipe(tap((r) => this.store(r)), map((r) => r.user));
  }

  /** Restores the session on app start using the stored refresh token. */
  restore(): Promise<void> {
    if (!localStorage.getItem(REFRESH_KEY)) return Promise.resolve();
    return new Promise((resolve) => this.refresh().subscribe({ next: () => resolve(), error: () => resolve() }));
  }

  /** Single-flight refresh: concurrent 401s share one refresh call. */
  refresh(): Observable<AuthResponse> {
    const rt = localStorage.getItem(REFRESH_KEY);
    if (!rt) throw new Error('No session');
    this.refreshing$ ??= this.http.post<AuthResponse>('/api/auth/refresh', { refreshToken: rt }).pipe(
      tap({ next: (r) => this.store(r), error: () => this.clear() }),
      finalize(() => (this.refreshing$ = null)),
      shareReplay(1),
    );
    return this.refreshing$;
  }

  logout(): void {
    const rt = localStorage.getItem(REFRESH_KEY);
    if (rt) this.http.post('/api/auth/logout', { refreshToken: rt }).subscribe({ error: () => {} });
    this.clear();
    this.router.navigateByUrl('/login');
  }

  changePassword(currentPassword: string, newPassword: string): Observable<void> {
    return this.http.post<void>('/api/auth/change-password', { currentPassword, newPassword });
  }

  homeUrl(): string {
    return this.isClient() ? '/client' : '/dashboard';
  }

  private store(r: AuthResponse): void {
    this.accessToken = r.accessToken;
    localStorage.setItem(REFRESH_KEY, r.refreshToken);
    this.user.set(r.user);
  }

  private clear(): void {
    this.accessToken = null;
    localStorage.removeItem(REFRESH_KEY);
    this.user.set(null);
  }
}
