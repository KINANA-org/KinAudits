import { DatePipe } from '@angular/common';
import { Component, computed, effect, inject, signal, untracked } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MAT_DIALOG_DATA, MatDialog, MatDialogModule } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatPaginatorModule, PageEvent } from '@angular/material/paginator';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { PlanningService, VisitDetailView, VisitReviewRow, VisitStatus } from './planning.service';

/** Read-only visit details with answers and GPS points (PLN-114). */
@Component({
  selector: 'ra-visit-detail',
  imports: [DatePipe, TranslatePipe, MatDialogModule, MatButtonModule, MatButtonToggleModule, MatIconModule, MatTableModule, FormsModule],
  template: `
    @let d = data;
    <h2 mat-dialog-title>{{ lang.pick(d.visit.outletName, d.visit.outletNameEn) }} <span class="muted">#{{ d.visit.visitId }}</span></h2>
    <mat-dialog-content>
      <div class="facts">
        <div><span class="muted">{{ 'planning.surveyor' | translate }}</span>{{ d.visit.employeeName }}</div>
        <div><span class="muted">{{ 'common.status' | translate }}</span>{{ lang.pick(d.visit.statusName, d.visit.statusNameEn) }}</div>
        <div><span class="muted">{{ 'planning.month' | translate }}</span>{{ d.visit.month }}/{{ d.visit.year }}</div>
        <div><span class="muted">{{ 'planning.location' | translate }}</span>{{ d.visit.cityName }} · {{ d.visit.regionName }} · {{ d.visit.districtName }}</div>
        <div><span class="muted">{{ 'planning.started' | translate }}</span>{{ (d.visit.startTime | date: 'dd/MM/yyyy HH:mm') ?? '—' }}</div>
        <div><span class="muted">{{ 'planning.ended' | translate }}</span>{{ (d.visit.endTime | date: 'dd/MM/yyyy HH:mm') ?? '—' }}</div>
        <div class="wide"><span class="muted">{{ 'nav.campaigns' | translate }}</span>
          @for (c of d.campaigns; track c.id; let last = $last) { {{ lang.pick(c.name, c.nameEn) }}@if (!last) {، } }
        </div>
        @if (d.visit.statusId === completed) {
          <div class="wide gps">
            @if (mapUrl(d.startLatitude, d.startLongitude); as u) { <a mat-stroked-button [href]="u" target="_blank" rel="noopener"><mat-icon>place</mat-icon>{{ 'planning.startPoint' | translate }}</a> }
            @if (mapUrl(d.endLatitude, d.endLongitude); as u) { <a mat-stroked-button [href]="u" target="_blank" rel="noopener"><mat-icon>flag</mat-icon>{{ 'planning.endPoint' | translate }}</a> }
          </div>
        }
        @if (d.surveyorComments) { <div class="wide"><span class="muted">{{ 'planning.comments' | translate }}</span>{{ d.surveyorComments }}</div> }
      </div>

      @if (d.answers.length) {
        <mat-button-toggle-group [(ngModel)]="group" hideSingleSelectionIndicator class="groups">
          @for (g of groups; track g) {
            <mat-button-toggle [value]="g" [disabled]="!count(g)">{{ 'planning.answers.' + g | translate }} ({{ count(g) }})</mat-button-toggle>
          }
        </mat-button-toggle-group>
        <div class="table-wrap">
          <table mat-table [dataSource]="rows()">
            <ng-container matColumnDef="entity">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.item' | translate }}</th>
              <td mat-cell *matCellDef="let a">{{ lang.pick(a.entity, a.entityEn) }}@if (a.coolerNo) { <span class="muted"> · {{ 'planning.cooler' | translate }} {{ a.coolerNo }}</span> }</td>
            </ng-container>
            <ng-container matColumnDef="question">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.question' | translate }}</th>
              <td mat-cell *matCellDef="let a">{{ lang.pick(a.question, a.questionEn) }}</td>
            </ng-container>
            <ng-container matColumnDef="answer">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.answerCol' | translate }}</th>
              <td mat-cell *matCellDef="let a"><strong>{{ lang.pick(a.answer, a.answerEn) }}</strong></td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols"></tr>
          </table>
        </div>
      } @else {
        <p class="muted">{{ 'planning.noAnswers' | translate }}</p>
      }
    </mat-dialog-content>
    <mat-dialog-actions align="end"><button mat-button mat-dialog-close>{{ 'common.close' | translate }}</button></mat-dialog-actions>
  `,
  styles: `
    mat-dialog-content { width: min(920px, 92vw); }
    .facts { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 12px 20px; margin-bottom: 16px; }
    .facts > div { display: flex; flex-direction: column; gap: 2px; }
    .facts .muted { font-size: 12px; }
    .wide { grid-column: 1 / -1; }
    .gps { flex-direction: row !important; gap: 12px !important; }
    .groups { margin-bottom: 12px; flex-wrap: wrap; }
    .table-wrap { max-height: 50vh; }
    table { width: 100%; }
  `,
})
export class VisitDetail {
  protected readonly data = inject<VisitDetailView>(MAT_DIALOG_DATA);
  protected readonly lang = inject(LanguageService);
  protected readonly completed = VisitStatus.Completed;
  protected readonly cols = ['entity', 'question', 'answer'];
  protected readonly groups = ['manufacturers', 'coolers', 'brands', 'products'];
  protected group = this.groups.find((g) => this.count(g)) ?? 'manufacturers';

  protected count(g: string): number { return this.data.answers.filter((a) => a.group === g).length; }
  protected rows() { return this.data.answers.filter((a) => a.group === this.group); }

  /** The legacy page embedded Google Maps with a hard-coded key (D-24); a plain map link needs no key. */
  protected mapUrl(lat?: number | null, lng?: number | null): string | null {
    return lat && lng ? `https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=17/${lat}/${lng}` : null;
  }
}

interface ReviewFilters {
  statusId: number | null; employeeId: number | null; cityId: number | null; regionId: number | null; districtId: number | null;
  outletTypeId: number | null; chainId: number | null; dealId: number | null; campaignId: number | null; outletName: string;
  dateFrom: string; dateTo: string;
}

/** Visit review (legacy Admin/Visit/VisitReview.aspx, PLN-110..115). */
@Component({
  selector: 'ra-visit-review',
  imports: [
    FormsModule, DatePipe, TranslatePipe, MatTableModule, MatPaginatorModule, MatFormFieldModule, MatInputModule, MatSelectModule,
    MatButtonModule, MatIconModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.visitReview' | translate }}</h1>
          <p class="muted">{{ 'master.total' | translate: { n: total() } }}</p>
        </div>
      </header>

      <section class="card filters">
        <div class="form-grid">
          <mat-form-field>
            <mat-label>{{ 'common.status' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.statusId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              <mat-option [value]="1">{{ 'planning.status.pending' | translate }}</mat-option>
              <mat-option [value]="3">{{ 'planning.status.completed' | translate }}</mat-option>
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.surveyor' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.employeeId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (s of surveyors(); track s.id) { <mat-option [value]="s.id">{{ s.name }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.city' | translate }}</mat-label>
            <mat-select [ngModel]="f.cityId" (ngModelChange)="pickCity($event)">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of cities(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.region' | translate }}</mat-label>
            <mat-select [ngModel]="f.regionId" (ngModelChange)="pickRegion($event)" [disabled]="!f.cityId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of regions(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.district' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.districtId" [disabled]="!f.regionId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of districts(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.outletType' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.outletTypeId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of outletTypes(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.chain' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.chainId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of chains(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.deal' | translate }}</mat-label>
            <mat-select [ngModel]="f.dealId" (ngModelChange)="pickDeal($event)">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of deals(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
            <mat-select [(ngModel)]="f.campaignId">
              <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
              @for (c of campaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
            </mat-select>
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.outletName' | translate }}</mat-label>
            <input matInput [(ngModel)]="f.outletName" (keyup.enter)="apply()" />
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.endedFrom' | translate }}</mat-label>
            <input matInput type="date" [(ngModel)]="f.dateFrom" [max]="f.dateTo" />
          </mat-form-field>
          <mat-form-field>
            <mat-label>{{ 'planning.endedTo' | translate }}</mat-label>
            <input matInput type="date" [(ngModel)]="f.dateTo" [min]="f.dateFrom" />
          </mat-form-field>
        </div>
        <div class="filter-actions">
          <button mat-button (click)="clear()">{{ 'planning.clear' | translate }}</button>
          <button mat-flat-button (click)="apply()"><mat-icon>search</mat-icon>{{ 'common.search' | translate }}</button>
        </div>
      </section>

      <section class="card table-card">
        @if (loading()) { <mat-progress-bar mode="indeterminate" /> }
        <div class="table-scroll">
          <table mat-table [dataSource]="rows()">
            <ng-container matColumnDef="outlet">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.outlet' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                {{ lang.pick(r.outletName, r.outletNameEn) }} @if (r.visitFreqNo > 1) { <span class="muted">#{{ r.visitFreqNo }}</span> }
                <div class="muted small">{{ r.outletTypeName }}@if (r.chainName) { · {{ r.chainName }} }</div>
              </td>
            </ng-container>
            <ng-container matColumnDef="location">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.location' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.districtName }}<div class="muted small">{{ r.cityName }} · {{ r.regionName }}</div></td>
            </ng-container>
            <ng-container matColumnDef="surveyor">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.surveyor' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.employeeName }}</td>
            </ng-container>
            <ng-container matColumnDef="month">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.month' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ r.month }}/{{ r.year }}</td>
            </ng-container>
            <ng-container matColumnDef="ended">
              <th mat-header-cell *matHeaderCellDef>{{ 'planning.ended' | translate }}</th>
              <td mat-cell *matCellDef="let r">{{ (r.endTime | date: 'dd/MM/yyyy HH:mm') ?? '—' }}</td>
            </ng-container>
            <ng-container matColumnDef="status">
              <th mat-header-cell *matHeaderCellDef>{{ 'common.status' | translate }}</th>
              <td mat-cell *matCellDef="let r">
                <span class="status-chip" [class.ok]="r.statusId === completed" [class.warn]="r.statusId !== completed">{{ lang.pick(r.statusName, r.statusNameEn) }}</span>
              </td>
            </ng-container>
            <ng-container matColumnDef="actions">
              <th mat-header-cell *matHeaderCellDef></th>
              <td mat-cell *matCellDef="let r" class="actions">
                <button mat-icon-button (click)="view(r)" [matTooltip]="'planning.view' | translate"><mat-icon>visibility</mat-icon></button>
                <!-- D-12: completed visits cannot be deleted from review either. -->
                @if (r.statusId !== completed) {
                  <button mat-icon-button (click)="remove(r)" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
                }
              </td>
            </ng-container>
            <tr mat-header-row *matHeaderRowDef="cols; sticky: true"></tr>
            <tr mat-row *matRowDef="let r; columns: cols"></tr>
            <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="cols.length">{{ 'common.noData' | translate }}</td></tr>
          </table>
        </div>
        <mat-paginator [length]="total()" [pageIndex]="page()" [pageSize]="pageSize()" [pageSizeOptions]="[20, 50, 100]" (page)="onPage($event)" />
      </section>
    </div>
  `,
  styles: `
    .filters { margin-bottom: 16px; }
    .filter-actions { display: flex; justify-content: flex-end; gap: 8px; margin-top: 8px; }
    .table-card { padding: 0; overflow: hidden; }
    .table-scroll { overflow: auto; max-height: calc(100vh - 420px); min-height: 200px; }
    table { width: 100%; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 32px; text-align: center; opacity: .7; }
    .small { font-size: 12px; }
  `,
})
export class VisitReview {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly completed = VisitStatus.Completed;
  protected readonly cols = ['outlet', 'location', 'surveyor', 'month', 'ended', 'status', 'actions'];
  protected readonly surveyors = signal<LookupItem[]>([]);
  protected readonly cities = signal<LookupItem[]>([]);
  protected readonly regions = signal<LookupItem[]>([]);
  protected readonly districts = signal<LookupItem[]>([]);
  protected readonly outletTypes = signal<LookupItem[]>([]);
  protected readonly chains = signal<LookupItem[]>([]);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly campaigns = signal<LookupItem[]>([]);

  protected f: ReviewFilters = this.empty();
  private readonly applied = signal<ReviewFilters>(this.empty());
  protected readonly rows = signal<VisitReviewRow[]>([]);
  protected readonly total = signal(0);
  protected readonly page = signal(0);
  protected readonly pageSize = signal(20); // PLN-112
  protected readonly loading = signal(false);
  private readonly reload = signal(0);
  private readonly query = computed(() => ({ ...this.applied(), page: this.page() + 1, pageSize: this.pageSize(), n: this.reload() }));

  constructor() {
    this.api.surveyors().subscribe((s) => this.surveyors.set(s));
    this.master.lookup('cities', null, true).subscribe((c) => this.cities.set(c));
    this.master.lookup('outlet-types', null, true).subscribe((c) => this.outletTypes.set(c));
    this.master.lookup('chains', null, true).subscribe((c) => this.chains.set(c));
    this.master.lookup('deals', null, true).subscribe((c) => this.deals.set(c));
    this.api.campaignOptions().subscribe((c) => this.campaigns.set(c));
    effect(() => {
      const { n: _n, ...q } = this.query();
      untracked(() => {
        this.loading.set(true);
        this.api.review(q).pipe(finalize(() => this.loading.set(false))).subscribe((r) => { this.rows.set(r.items); this.total.set(r.total); });
      });
    });
  }

  private empty(): ReviewFilters {
    return { statusId: null, employeeId: null, cityId: null, regionId: null, districtId: null, outletTypeId: null, chainId: null,
      dealId: null, campaignId: null, outletName: '', dateFrom: '', dateTo: '' };
  }

  protected apply(): void { this.page.set(0); this.applied.set({ ...this.f }); }
  protected clear(): void { this.f = this.empty(); this.regions.set([]); this.districts.set([]); this.apply(); }

  protected pickCity(id: number | null): void {
    this.f.cityId = id; this.f.regionId = null; this.f.districtId = null; this.districts.set([]);
    if (id) this.master.lookup('regions', id, true).subscribe((r) => this.regions.set(r)); else this.regions.set([]);
  }
  protected pickRegion(id: number | null): void {
    this.f.regionId = id; this.f.districtId = null;
    if (id) this.master.lookup('districts', id, true).subscribe((r) => this.districts.set(r)); else this.districts.set([]);
  }
  protected pickDeal(id: number | null): void {
    this.f.dealId = id; this.f.campaignId = null;
    this.api.campaignOptions(id).subscribe((c) => this.campaigns.set(c));
  }

  protected onPage(e: PageEvent): void { this.pageSize.set(e.pageSize); this.page.set(e.pageIndex); }

  protected view(r: VisitReviewRow): void {
    this.api.visit(r.visitId).subscribe((d) => this.dialog.open(VisitDetail, { data: d, direction: this.lang.dir(), maxWidth: '95vw' }));
  }

  protected remove(r: VisitReviewRow): void {
    if (!confirm(this.t.instant('planning.confirmRemoveVisits', { n: 1 }))) return;
    this.api.removeVisits([r.visitId]).subscribe(() => {
      this.snack.open(this.t.instant('common.deleted'), undefined, { duration: 2500 });
      this.reload.update((n) => n + 1);
    });
  }
}
