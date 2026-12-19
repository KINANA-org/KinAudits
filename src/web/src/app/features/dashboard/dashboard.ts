import { DecimalPipe, PercentPipe } from '@angular/common';
import { HttpClient, HttpParams } from '@angular/common/http';
import { Component, ElementRef, effect, inject, signal, viewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { TranslatePipe } from '@ngx-translate/core';
import { BarController, BarElement, CategoryScale, Chart, Legend, LinearScale, Tooltip } from 'chart.js';
import { LanguageService } from '../../core/i18n/language.service';

Chart.register(BarController, BarElement, CategoryScale, LinearScale, Tooltip, Legend);

interface CountByName { name: string; nameEn?: string; total: number; completed: number }
interface DashboardData {
  schedules: { scheduleId: number; year: number; monthNo: number }[];
  scheduleId?: number;
  visits: number; completed: number; pending: number;
  activeOutlets: number; activeProducts: number; activeCampaigns: number; activeSurveyors: number;
  byCity: CountByName[]; bySurveyor: CountByName[];
}

@Component({
  selector: 'ra-dashboard',
  imports: [FormsModule, TranslatePipe, DecimalPipe, PercentPipe, MatFormFieldModule, MatSelectModule, MatIconModule, MatProgressBarModule],
  template: `
    <div class="page">
      <header class="head">
        <div>
          <h1>{{ 'dashboard.title' | translate }}</h1>
          <p class="muted">{{ 'dashboard.subtitle' | translate }}</p>
        </div>
        @if (data(); as d) {
          <mat-form-field class="schedule">
            <mat-label>{{ 'dashboard.schedule' | translate }}</mat-label>
            <mat-select [ngModel]="d.scheduleId" (ngModelChange)="load($event)">
              @for (s of d.schedules; track s.scheduleId) {
                <mat-option [value]="s.scheduleId">{{ monthName(s.monthNo) }} {{ s.year }}</mat-option>
              }
            </mat-select>
          </mat-form-field>
        }
      </header>

      @if (data(); as d) {
        <section class="kpis">
          <div class="card kpi"><mat-icon>event_note</mat-icon><b>{{ d.visits | number }}</b><span>{{ 'dashboard.visits' | translate }}</span></div>
          <div class="card kpi ok"><mat-icon>task_alt</mat-icon><b>{{ d.completed | number }}</b><span>{{ 'dashboard.completed' | translate }}</span></div>
          <div class="card kpi warn"><mat-icon>pending_actions</mat-icon><b>{{ d.pending | number }}</b><span>{{ 'dashboard.pending' | translate }}</span></div>
          <div class="card kpi"><mat-icon>speed</mat-icon><b>{{ (d.visits ? d.completed / d.visits : 0) | percent: '1.0-1' }}</b><span>{{ 'dashboard.completion' | translate }}</span></div>
        </section>
        <section class="kpis small">
          <div class="card kpi"><mat-icon>storefront</mat-icon><b>{{ d.activeOutlets | number }}</b><span>{{ 'dashboard.outlets' | translate }}</span></div>
          <div class="card kpi"><mat-icon>shopping_basket</mat-icon><b>{{ d.activeProducts | number }}</b><span>{{ 'dashboard.products' | translate }}</span></div>
          <div class="card kpi"><mat-icon>campaign</mat-icon><b>{{ d.activeCampaigns | number }}</b><span>{{ 'dashboard.campaigns' | translate }}</span></div>
          <div class="card kpi"><mat-icon>badge</mat-icon><b>{{ d.activeSurveyors | number }}</b><span>{{ 'dashboard.surveyors' | translate }}</span></div>
        </section>

        <section class="grid2">
          <div class="card">
            <h3>{{ 'dashboard.byCity' | translate }}</h3>
            <div class="chart"><canvas #cityChart></canvas></div>
          </div>
          <div class="card">
            <h3>{{ 'dashboard.bySurveyor' | translate }}</h3>
            @for (s of d.bySurveyor; track s.name) {
              <div class="bar-row">
                <span class="name">{{ s.name }}</span>
                <mat-progress-bar mode="determinate" [value]="s.total ? (100 * s.completed) / s.total : 0" />
                <span class="num">{{ s.completed }}/{{ s.total }}</span>
              </div>
            } @empty { <p class="muted">{{ 'common.noData' | translate }}</p> }
          </div>
        </section>
      } @else {
        <mat-progress-bar mode="indeterminate" />
      }
    </div>
  `,
  styles: `
    .head { display: flex; justify-content: space-between; align-items: flex-start; flex-wrap: wrap; gap: 16px; }
    .head h1 { margin: 0; }
    .muted { opacity: .7; margin: 4px 0 0; }
    .schedule { min-width: 200px; }
    .kpis { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 16px; margin: 16px 0; }
    .kpi { display: grid; grid-template-columns: auto 1fr; grid-template-rows: auto auto; column-gap: 12px; align-items: center; }
    .kpi mat-icon { grid-row: span 2; font-size: 32px; width: 32px; height: 32px; color: var(--mat-sys-primary); }
    .kpi b { font-size: 1.8rem; line-height: 1.1; }
    .kpi span { opacity: .75; }
    .kpi.ok mat-icon { color: #2e7d32; }
    .kpi.warn mat-icon { color: var(--mat-sys-error); }
    .small .kpi b { font-size: 1.3rem; }
    .grid2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(380px, 1fr)); gap: 16px; }
    .chart { position: relative; height: 320px; }
    .bar-row { display: grid; grid-template-columns: 160px 1fr 70px; gap: 12px; align-items: center; margin: 10px 0; }
    .bar-row .name { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .bar-row .num { text-align: end; font-variant-numeric: tabular-nums; }
  `,
})
export class Dashboard {
  private readonly http = inject(HttpClient);
  protected readonly lang = inject(LanguageService);
  protected readonly data = signal<DashboardData | null>(null);
  private readonly canvas = viewChild<ElementRef<HTMLCanvasElement>>('cityChart');
  private chart?: Chart;

  constructor() {
    this.load();
    effect(() => {
      const el = this.canvas();
      const d = this.data();
      const ar = this.lang.lang() === 'ar';
      if (!el || !d) return;
      this.chart?.destroy();
      const css = getComputedStyle(document.documentElement);
      this.chart = new Chart(el.nativeElement, {
        type: 'bar',
        data: {
          labels: d.byCity.map((c) => this.lang.pick(c.name, c.nameEn)),
          datasets: [
            { label: ar ? 'منفذة' : 'Completed', data: d.byCity.map((c) => c.completed), backgroundColor: '#2e7d32', borderRadius: 6 },
            { label: ar ? 'متبقية' : 'Remaining', data: d.byCity.map((c) => c.total - c.completed), backgroundColor: css.getPropertyValue('--mat-sys-error').trim() || '#c62828', borderRadius: 6 },
          ],
        },
        options: {
          responsive: true, maintainAspectRatio: false,
          scales: { x: { stacked: true, reverse: ar }, y: { stacked: true, position: ar ? 'right' : 'left' } },
          plugins: { legend: { position: 'bottom', rtl: ar } },
        },
      });
    });
  }

  protected load(scheduleId?: number): void {
    const params = scheduleId ? new HttpParams().set('scheduleId', scheduleId) : undefined;
    this.http.get<DashboardData>('/api/dashboard', { params }).subscribe((d) => this.data.set(d));
  }

  protected monthName(m: number): string {
    return new Date(2000, m - 1, 1).toLocaleString(this.lang.lang() === 'ar' ? 'ar-EG' : 'en-GB', { month: 'long' });
  }
}
