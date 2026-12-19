import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { Router, RouterLink } from '@angular/router';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Subject, debounceTime, finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { CampaignListItem, PlanningService } from './planning.service';

/** Campaigns (legacy UpdateDeal.aspx campaign grid + AddCampaign entry points, PLN-010). */
@Component({
  selector: 'ra-campaign-list',
  imports: [
    FormsModule, RouterLink, TranslatePipe, MatTableModule, MatFormFieldModule, MatInputModule, MatSelectModule, MatButtonModule,
    MatButtonToggleModule, MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.campaigns' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: rows().length } }}</p>
        </div>
        <a mat-flat-button routerLink="/planning/campaigns/new" [queryParams]="{ dealId: dealId() }"><mat-icon>add</mat-icon>{{ 'common.add' | translate }}</a>
      </header>

      <section class="card filters">
        <mat-form-field class="search">
          <mat-icon matPrefix>search</mat-icon>
          <mat-label>{{ 'common.search' | translate }}</mat-label>
          <input matInput [ngModel]="search()" (ngModelChange)="search$.next($event)" />
        </mat-form-field>
        <mat-form-field>
          <mat-label>{{ 'planning.deal' | translate }}</mat-label>
          <mat-select [ngModel]="dealId()" (ngModelChange)="dealId.set($event)">
            <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
            @for (d of deals(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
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
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.campaign' | translate }}</th>
              <td mat-cell *matCellDef="let r"><a class="link" [routerLink]="['/planning/campaigns', r.campaignId]">{{ lang.pick(r.campaignName, r.campaignNameEn) }}</a></td>
            </ng-container>
            <ng-container matColumnDef="deal">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.deal' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ lang.pick(r.dealName, r.dealNameEn) }}<div class="muted small">{{ r.customerName }}</div></td>
            </ng-container>
            <ng-container matColumnDef="scope">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.scope' | translate }}</th>
              <td mat-cell *matCellDef="let r" class="muted small">
                {{ 'planning.scopeSummary' | translate: { d: r.districts, m: r.manufacturers, r: r.reportSets } }}
              </td>
            </ng-container>
            <ng-container matColumnDef="visits">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.visits' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.visits }}</td>
            </ng-container>
            <ng-container matColumnDef="configured">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.configured' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <span class="status-chip" [class.ok]="r.isConfigured" [class.warn]="!r.isConfigured">{{ (r.isConfigured ? 'planning.ready' : 'planning.draft') | translate }}</span>
              </td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r"><span class="status-chip" [class.off]="!r.isActive">{{ (r.isActive ? 'common.active' : 'common.inactive') | translate }}</span></td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <a mat-icon-button [routerLink]="['/planning/campaigns', r.campaignId]" [matTooltip]="'common.edit' | translate"><mat-icon>edit</mat-icon></a>
                <button mat-icon-button (click)="toggle(r)" [matTooltip]="(r.isActive ? 'master.freeze' : 'master.activate') | translate">
                  <mat-icon>{{ r.isActive ? 'pause_circle' : 'play_circle' }}</mat-icon>
                </button>
                <button mat-icon-button (click)="remove(r)" [disabled]="r.visits > 0" [matTooltip]="(r.visits > 0 ? 'planning.cannotDeleteVisited' : 'common.delete') | translate">
                  <mat-icon>delete</mat-icon>
                </button>
              </td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols" [class.inactive]="!r.isActive"></tr>
            <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="cols.length">{{ 'common.noData' | translate }}</td></tr>
          </table>
        </div>
      </section>
    </div>
  `,
  styles: `
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters .search { flex: 1 1 260px; }
    .filters mat-form-field { min-width: 220px; width: auto; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 300px); }
    table { width: 100%; }
    tr.inactive td { opacity: .55; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .small { font-size: 12px; }
    .link { color: var(--mat-sys-primary); text-decoration: none; font-weight: 500; }
  `,
})
export class CampaignList {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);
  protected readonly router = inject(Router);

  protected readonly cols = ['name', 'deal', 'scope', 'visits', 'configured', 'status', 'actions'];
  protected readonly rows = signal<CampaignListItem[]>([]);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly loading = signal(false);
  protected readonly search = signal('');
  protected readonly dealId = signal<number | null>(null);
  protected readonly status = signal('all');
  protected readonly search$ = new Subject<string>();
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ search: this.search(), dealId: this.dealId(), status: this.status(), n: this.reload() }));

  constructor() {
    this.master.lookup('deals', null, true).subscribe((d) => this.deals.set(d));
    this.search$.pipe(debounceTime(300)).subscribe((s) => this.search.set(s));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.campaigns(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => this.rows.set(r));
      });
    });
  }

  protected toggle(r: CampaignListItem): void {
    if (r.isActive && !confirm(this.t.instant('master.confirmFreeze'))) return;
    this.api.setCampaignActive(r.campaignId, !r.isActive).subscribe(() => this.reload.update((n) => n + 1));
  }

  protected remove(r: CampaignListItem): void {
    if (!confirm(this.t.instant('planning.confirmDeleteCampaign'))) return;
    this.api.deleteCampaign(r.campaignId).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}
