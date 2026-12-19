import { Component, computed, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatExpansionModule } from '@angular/material/expansion';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatMenuModule } from '@angular/material/menu';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTooltipModule } from '@angular/material/tooltip';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Observable, finalize } from 'rxjs';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { BulkResult, OutletDistrict, PlanVisit, PlanningService, SurveyorPlan, VisitStatus } from './planning.service';

type BulkAction = 'remove' | 'reassign' | 'copy' | 'addCampaign' | 'removeCampaign';

/** Monthly visit planning (legacy Admin/Visit/Visits.aspx, PLN-090..103). */
@Component({
  selector: 'ra-visit-planning',
  imports: [
    FormsModule, TranslatePipe, MatFormFieldModule, MatSelectModule, MatInputModule, MatButtonModule, MatIconModule, MatCheckboxModule,
    MatExpansionModule, MatProgressBarModule, MatMenuModule, MatTooltipModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <h1>{{ 'nav.planVisits' | translate }}</h1>
          <p class="muted">{{ 'planning.planHint' | translate }}</p>
        </div>
      </header>

      <section class="card filters">
        <mat-form-field>
          <mat-label>{{ 'planning.surveyor' | translate }}</mat-label>
          <mat-select [ngModel]="employeeId()" (ngModelChange)="employeeId.set($event); loadPlan()">
            @for (s of surveyors(); track s.id) { <mat-option [value]="s.id">{{ s.name }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field class="narrow">
          <mat-label>{{ 'planning.month' | translate }}</mat-label>
          <mat-select [ngModel]="month()" (ngModelChange)="month.set($event); loadPlan(); refreshOutlets()">
            @for (m of months(); track m.id) { <mat-option [value]="m.id">{{ lang.pick(m.name, m.nameEn) }}</mat-option> }
          </mat-select>
        </mat-form-field>
        <mat-form-field class="narrow">
          <mat-label>{{ 'planning.year' | translate }}</mat-label>
          <mat-select [ngModel]="year()" (ngModelChange)="year.set($event); loadPlan(); refreshOutlets()">
            @for (y of years; track y) { <mat-option [value]="y">{{ y }}</mat-option> }
          </mat-select>
        </mat-form-field>
        @if (isPast()) { <span class="status-chip warn">{{ 'planning.pastMonth' | translate }}</span> }
      </section>

      <div class="columns">
        <!-- ===================== the surveyor's plan -->
        <section class="card">
          <div class="section-head">
            <h2>{{ 'planning.currentPlan' | translate }}</h2>
            @if (plan(); as p) {
              <span class="muted">{{ 'planning.planCounts' | translate: { t: p.total, c: p.completed } }}</span>
            }
            <span class="spacer"></span>
            <button mat-stroked-button [matMenuTriggerFor]="actions" [disabled]="!selectedVisits().size">
              {{ 'planning.actions' | translate }} ({{ selectedVisits().size }}) <mat-icon iconPositionEnd>expand_more</mat-icon>
            </button>
            <mat-menu #actions="matMenu">
              <button mat-menu-item (click)="openBulk('reassign')"><mat-icon>swap_horiz</mat-icon>{{ 'planning.reassign' | translate }}</button>
              <button mat-menu-item (click)="openBulk('copy')"><mat-icon>content_copy</mat-icon>{{ 'planning.copyTo' | translate }}</button>
              <button mat-menu-item (click)="openBulk('addCampaign')"><mat-icon>playlist_add</mat-icon>{{ 'planning.addCampaign' | translate }}</button>
              <button mat-menu-item (click)="openBulk('removeCampaign')"><mat-icon>playlist_remove</mat-icon>{{ 'planning.removeCampaign' | translate }}</button>
              <button mat-menu-item (click)="runBulk('remove')"><mat-icon>delete</mat-icon>{{ 'planning.removeVisits' | translate }}</button>
            </mat-menu>
          </div>

          @if (bulk(); as b) {
            <div class="bulk">
              @switch (b) {
                @case ('reassign') {
                  <mat-form-field>
                    <mat-label>{{ 'planning.newSurveyor' | translate }}</mat-label>
                    <mat-select [(ngModel)]="bulkEmployee">
                      @for (s of otherSurveyors(); track s.id) { <mat-option [value]="s.id">{{ s.name }}</mat-option> }
                    </mat-select>
                  </mat-form-field>
                }
                @case ('copy') {
                  <mat-form-field class="narrow">
                    <mat-label>{{ 'planning.month' | translate }}</mat-label>
                    <mat-select [(ngModel)]="bulkMonth">@for (m of months(); track m.id) { <mat-option [value]="m.id">{{ lang.pick(m.name, m.nameEn) }}</mat-option> }</mat-select>
                  </mat-form-field>
                  <mat-form-field class="narrow">
                    <mat-label>{{ 'planning.year' | translate }}</mat-label>
                    <mat-select [(ngModel)]="bulkYear">@for (y of years; track y) { <mat-option [value]="y">{{ y }}</mat-option> }</mat-select>
                  </mat-form-field>
                }
                @default {
                  <mat-form-field>
                    <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
                    <mat-select [(ngModel)]="bulkCampaign">
                      @for (c of (b === 'removeCampaign' ? selectedCampaigns() : campaigns()); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
                    </mat-select>
                  </mat-form-field>
                }
              }
              <button mat-flat-button (click)="runBulk(b)">{{ 'planning.apply' | translate }}</button>
              <button mat-button (click)="bulk.set(null)">{{ 'common.cancel' | translate }}</button>
            </div>
          }

          @if (planLoading()) { <mat-progress-bar mode="indeterminate" /> }
          @if (!employeeId()) {
            <p class="muted empty">{{ 'planning.pickSurveyor' | translate }}</p>
          } @else if (plan(); as p) {
            @if (p.scheduleId && !p.scheduleActive) { <p class="status-chip warn">{{ 'planning.scheduleInactive' | translate }}</p> }
            <mat-accordion multi>
              @for (d of p.districts; track d.districtId) {
                <mat-expansion-panel>
                  <mat-expansion-panel-header>
                    <mat-panel-title>
                      <mat-checkbox (click)="$event.stopPropagation()" [checked]="allVisitsSelected(d.visits)"
                        [indeterminate]="someVisitsSelected(d.visits)" (change)="selectVisits(d.visits, $event.checked)" />
                      {{ lang.pick(d.districtName, d.districtNameEn) }}
                    </mat-panel-title>
                    <mat-panel-description>{{ d.visits.length }}</mat-panel-description>
                  </mat-expansion-panel-header>
                  @for (v of d.visits; track v.visitId) {
                    <div class="visit">
                      <mat-checkbox [checked]="selectedVisits().has(v.visitId)" (change)="selectVisits([v], $event.checked)" />
                      <div class="grow">
                        <div>{{ lang.pick(v.outletName, v.outletNameEn) }} @if (v.visitFreqNo > 1) { <span class="freq">#{{ v.visitFreqNo }}</span> }</div>
                        <div class="muted small">
                          @for (c of v.campaigns; track c.id; let last = $last) { {{ lang.pick(c.name, c.nameEn) }}@if (!last) {، } }
                          @if (!v.campaigns.length) { <span class="warn-text">{{ 'planning.noCampaign' | translate }}</span> }
                        </div>
                      </div>
                      <span class="status-chip" [class.ok]="v.statusId === completed" [class.warn]="v.statusId !== completed">{{ lang.pick(v.statusName, v.statusNameEn) }}</span>
                    </div>
                  }
                </mat-expansion-panel>
              }
            </mat-accordion>
            @if (!p.districts.length) { <p class="muted empty">{{ 'planning.noVisits' | translate }}</p> }
          }
        </section>

        <!-- ===================== outlets to assign -->
        <section class="card">
          <div class="section-head"><h2>{{ 'planning.assignOutlets' | translate }}</h2></div>
          <div class="form-grid">
            <mat-form-field>
              <mat-label>{{ 'planning.city' | translate }}</mat-label>
              <mat-select [ngModel]="cityId()" (ngModelChange)="pickCity($event)">
                @for (c of cities(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.region' | translate }}</mat-label>
              <mat-select [ngModel]="regionId()" (ngModelChange)="pickRegion($event)" [disabled]="!cityId()">
                @for (c of regions(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.district' | translate }}</mat-label>
              <mat-select [ngModel]="districtId()" (ngModelChange)="districtId.set($event); refreshOutlets()" [disabled]="!regionId()">
                @for (c of districts(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.outletType' | translate }}</mat-label>
              <mat-select [ngModel]="outletTypeId()" (ngModelChange)="outletTypeId.set($event); refreshOutlets()">
                <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                @for (c of outletTypes(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.chain' | translate }}</mat-label>
              <mat-select [ngModel]="chainId()" (ngModelChange)="chainId.set($event); refreshOutlets()">
                <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                @for (c of chains(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.outletName' | translate }}</mat-label>
              <input matInput [(ngModel)]="outletName" (keyup.enter)="refreshOutlets()" />
              <button matSuffix mat-icon-button (click)="refreshOutlets()"><mat-icon>search</mat-icon></button>
            </mat-form-field>
          </div>

          @if (outletsLoading()) { <mat-progress-bar mode="indeterminate" /> }
          @for (d of outletGroups(); track d.districtId) {
            <div class="district-head">
              <mat-checkbox [checked]="allOutletsSelected(d)" [indeterminate]="someOutletsSelected(d)" (change)="selectOutlets(d, $event.checked)">
                {{ lang.pick(d.districtName, d.districtNameEn) }}
              </mat-checkbox>
              <span class="muted small">{{ 'planning.assignedCount' | translate: { a: d.assigned, t: d.outlets.length } }}</span>
            </div>
            <div class="outlets">
              @for (o of d.outlets; track o.outletId) {
                <label class="outlet" [class.assigned]="o.assigned">
                  <mat-checkbox [checked]="selectedOutlets().has(o.outletId)" (change)="toggleOutlet(o.outletId, $event.checked)" />
                  <div class="grow">
                    <div>{{ lang.pick(o.outletName, o.outletNameEn) }}</div>
                    <div class="muted small">{{ o.outletTypeName }}@if (o.chainName) { · {{ o.chainName }} }@if (o.address) { · {{ o.address }} }</div>
                  </div>
                  <span class="status-chip" [class.ok]="o.assigned">{{ (o.assigned ? 'planning.assigned' : 'planning.notAssigned') | translate }}</span>
                </label>
              }
            </div>
          }
          @if (districtId() && !outletsLoading() && !outletGroups().length) { <p class="muted empty">{{ 'common.noData' | translate }}</p> }
          @if (!districtId()) { <p class="muted empty">{{ 'planning.pickDistrict' | translate }}</p> }

          <div class="assign-bar">
            <mat-form-field>
              <mat-label>{{ 'planning.deal' | translate }}</mat-label>
              <mat-select [ngModel]="dealId()" (ngModelChange)="pickDeal($event)">
                <mat-option [value]="null">{{ 'common.all' | translate }}</mat-option>
                @for (d of deals(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <mat-form-field>
              <mat-label>{{ 'planning.campaign' | translate }}</mat-label>
              <mat-select [(ngModel)]="campaignId" required>
                @for (c of campaigns(); track c.id) { <mat-option [value]="c.id">{{ lang.pick(c.name, c.nameEn) }}</mat-option> }
              </mat-select>
            </mat-form-field>
            <button mat-flat-button (click)="assign()" [disabled]="busy() || isPast() || !employeeId() || !campaignId || !selectedOutlets().size">
              <mat-icon>add_task</mat-icon>{{ 'planning.assign' | translate }} ({{ selectedOutlets().size }})
            </button>
          </div>
        </section>
      </div>
    </div>
  `,
  styles: `
    .filters { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-bottom: 16px; }
    .filters mat-form-field { width: 260px; }
    .filters mat-form-field.narrow, .bulk .narrow { width: 150px; }
    .columns { display: grid; gap: 16px; grid-template-columns: repeat(auto-fit, minmax(440px, 1fr)); align-items: start; }
    .section-head { display: flex; align-items: center; gap: 12px; margin-bottom: 12px; flex-wrap: wrap; }
    .section-head h2 { margin: 0; font: var(--mat-sys-title-medium); }
    .bulk { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; padding: 12px; margin-bottom: 12px; border-radius: 10px; background: var(--mat-sys-surface-container); }
    .bulk mat-form-field { width: 240px; }
    .visit, .outlet { display: flex; align-items: center; gap: 8px; padding: 6px 0; border-bottom: 1px solid var(--mat-sys-outline-variant); }
    .visit:last-child, .outlet:last-child { border-bottom: 0; }
    .outlet { cursor: pointer; }
    .outlet.assigned { background: color-mix(in srgb, var(--ra-accent-success) 5%, transparent); }
    .grow { flex: 1; min-width: 0; }
    .small { font-size: 12px; }
    .freq { font-size: 11px; padding: 1px 6px; border-radius: 8px; background: var(--mat-sys-secondary-container); }
    .warn-text { color: var(--ra-accent-warning); }
    .empty { text-align: center; padding: 24px; }
    .district-head { display: flex; align-items: center; justify-content: space-between; margin-top: 8px; }
    .outlets { max-height: 380px; overflow: auto; padding-inline-start: 8px; }
    .assign-bar { display: flex; flex-wrap: wrap; gap: 12px; align-items: center; margin-top: 16px; padding-top: 16px; border-top: 1px solid var(--mat-sys-outline-variant); }
    .assign-bar mat-form-field { width: 220px; }
    mat-panel-title { display: flex; align-items: center; gap: 4px; }
  `,
})
export class VisitPlanning {
  protected readonly lang = inject(LanguageService);
  private readonly api = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);

  protected readonly completed = VisitStatus.Completed;
  private readonly now = new Date();
  /** Past years stay viewable (legacy data starts in 2015); assigning is limited to the current month onwards. */
  protected readonly years = Array.from({ length: this.now.getFullYear() + 3 - 2015 }, (_, i) => this.now.getFullYear() + 2 - i);

  protected readonly surveyors = signal<LookupItem[]>([]);
  protected readonly months = signal<LookupItem[]>([]);
  protected readonly cities = signal<LookupItem[]>([]);
  protected readonly regions = signal<LookupItem[]>([]);
  protected readonly districts = signal<LookupItem[]>([]);
  protected readonly outletTypes = signal<LookupItem[]>([]);
  protected readonly chains = signal<LookupItem[]>([]);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly campaigns = signal<LookupItem[]>([]);

  // PLN-090: defaults to the current month.
  protected readonly employeeId = signal<number | null>(null);
  protected readonly month = signal(this.now.getMonth() + 1);
  protected readonly year = signal(this.now.getFullYear());
  protected readonly cityId = signal<number | null>(null);
  protected readonly regionId = signal<number | null>(null);
  protected readonly districtId = signal<number | null>(null);
  protected readonly outletTypeId = signal<number | null>(null);
  protected readonly chainId = signal<number | null>(null);
  protected readonly dealId = signal<number | null>(null);
  protected outletName = '';
  protected campaignId: number | null = null;

  protected readonly plan = signal<SurveyorPlan | null>(null);
  protected readonly outletGroups = signal<OutletDistrict[]>([]);
  protected readonly selectedVisits = signal(new Set<number>());
  protected readonly selectedOutlets = signal(new Set<number>());
  protected readonly planLoading = signal(false);
  protected readonly outletsLoading = signal(false);
  protected readonly busy = signal(false);
  protected readonly bulk = signal<BulkAction | null>(null);
  protected bulkEmployee: number | null = null;
  protected bulkMonth = this.now.getMonth() + 1;
  protected bulkYear = this.now.getFullYear();
  protected bulkCampaign: number | null = null;

  /** PLN-094: a past month can be viewed but not assigned to. */
  protected readonly isPast = computed(() => this.year() * 12 + this.month() < this.now.getFullYear() * 12 + this.now.getMonth() + 1);
  protected readonly otherSurveyors = computed(() => this.surveyors().filter((s) => s.id !== this.employeeId()));
  private readonly allVisits = computed(() => this.plan()?.districts.flatMap((d) => d.visits) ?? []);
  protected readonly selectedCampaigns = computed(() => {
    const ids = this.selectedVisits();
    const map = new Map<number, LookupItem>();
    for (const v of this.allVisits()) if (ids.has(v.visitId)) for (const c of v.campaigns) map.set(c.id, c);
    return [...map.values()];
  });

  constructor() {
    this.api.surveyors().subscribe((s) => this.surveyors.set(s));
    this.master.lookup('months').subscribe((m) => this.months.set(m));
    this.master.lookup('cities').subscribe((c) => this.cities.set(c));
    this.master.lookup('outlet-types').subscribe((c) => this.outletTypes.set(c));
    this.master.lookup('chains').subscribe((c) => this.chains.set(c));
    this.master.lookup('deals').subscribe((c) => this.deals.set(c));
    this.api.campaignOptions().subscribe((c) => this.campaigns.set(c));
  }

  protected loadPlan(): void {
    const id = this.employeeId();
    this.selectedVisits.set(new Set());
    this.bulk.set(null);
    if (!id) { this.plan.set(null); return; }
    this.planLoading.set(true);
    this.api.plan(id, this.year(), this.month()).pipe(finalize(() => this.planLoading.set(false))).subscribe((p) => this.plan.set(p));
  }

  protected pickCity(id: number): void {
    this.cityId.set(id); this.regionId.set(null); this.districtId.set(null); this.districts.set([]); this.outletGroups.set([]);
    this.master.lookup('regions', id).subscribe((r) => this.regions.set(r));
  }

  protected pickRegion(id: number): void {
    this.regionId.set(id); this.districtId.set(null); this.outletGroups.set([]);
    this.master.lookup('districts', id).subscribe((r) => this.districts.set(r));
  }

  protected pickDeal(id: number | null): void {
    this.dealId.set(id);
    this.campaignId = null;
    this.api.campaignOptions(id).subscribe((c) => this.campaigns.set(c));
  }

  protected refreshOutlets(): void {
    const districtId = this.districtId();
    if (!districtId) return;
    this.outletsLoading.set(true);
    this.api.outlets({ year: this.year(), month: this.month(), districtId, outletTypeId: this.outletTypeId(), chainId: this.chainId(), name: this.outletName })
      .pipe(finalize(() => this.outletsLoading.set(false)))
      .subscribe((g) => { this.outletGroups.set(g); this.selectedOutlets.set(new Set()); });
  }

  // ------------------------------------------------ selection helpers
  protected allVisitsSelected(vs: PlanVisit[]): boolean { return vs.length > 0 && vs.every((v) => this.selectedVisits().has(v.visitId)); }
  protected someVisitsSelected(vs: PlanVisit[]): boolean { const n = vs.filter((v) => this.selectedVisits().has(v.visitId)).length; return n > 0 && n < vs.length; }
  protected selectVisits(vs: PlanVisit[], on: boolean): void {
    const s = new Set(this.selectedVisits());
    for (const v of vs) { if (on) s.add(v.visitId); else s.delete(v.visitId); }
    this.selectedVisits.set(s);
  }
  protected allOutletsSelected(d: OutletDistrict): boolean { return d.outlets.length > 0 && d.outlets.every((o) => this.selectedOutlets().has(o.outletId)); }
  protected someOutletsSelected(d: OutletDistrict): boolean { const n = d.outlets.filter((o) => this.selectedOutlets().has(o.outletId)).length; return n > 0 && n < d.outlets.length; }
  protected selectOutlets(d: OutletDistrict, on: boolean): void {
    const s = new Set(this.selectedOutlets());
    for (const o of d.outlets) { if (on) s.add(o.outletId); else s.delete(o.outletId); }
    this.selectedOutlets.set(s);
  }
  protected toggleOutlet(id: number, on: boolean): void {
    const s = new Set(this.selectedOutlets());
    if (on) s.add(id); else s.delete(id);
    this.selectedOutlets.set(s);
  }

  // ------------------------------------------------ actions

  /** PLN-095..097: one new visit per outlet (an already-assigned outlet gets another visit frequency). */
  protected assign(): void {
    const ids = [...this.selectedOutlets()];
    const already = this.outletGroups().flatMap((d) => d.outlets).filter((o) => ids.includes(o.outletId) && o.assigned).length;
    if (already && !confirm(this.t.instant('planning.confirmReassignOutlets', { n: already }))) return;
    this.busy.set(true);
    this.api.assign({ employeeId: this.employeeId()!, year: this.year(), month: this.month(), campaignId: this.campaignId!, outletIds: ids })
      .pipe(finalize(() => this.busy.set(false)))
      .subscribe((r) => { this.report(r); this.loadPlan(); this.refreshOutlets(); });
  }

  protected openBulk(action: BulkAction): void {
    this.bulkCampaign = null;
    this.bulkEmployee = null;
    this.bulk.set(action);
  }

  protected runBulk(action: BulkAction): void {
    const ids = [...this.selectedVisits()];
    let call: Observable<BulkResult>;
    switch (action) {
      case 'remove':
        if (!confirm(this.t.instant('planning.confirmRemoveVisits', { n: ids.length }))) return;
        call = this.api.removeVisits(ids); break;
      case 'reassign':
        if (!this.bulkEmployee) return;
        call = this.api.reassign(ids, this.bulkEmployee); break;
      case 'copy':
        call = this.api.copy(ids, this.bulkYear, this.bulkMonth); break;
      case 'addCampaign':
        if (!this.bulkCampaign) return;
        call = this.api.addCampaign(ids, this.bulkCampaign); break;
      case 'removeCampaign':
        if (!this.bulkCampaign) return;
        call = this.api.removeCampaign(ids, this.bulkCampaign); break;
    }
    this.busy.set(true);
    call.pipe(finalize(() => this.busy.set(false))).subscribe((r) => { this.report(r); this.bulk.set(null); this.loadPlan(); this.refreshOutlets(); });
  }

  private report(r: BulkResult): void {
    let msg = this.t.instant('planning.bulkDone', { n: r.done });
    if (r.skipped.length) msg += ' · ' + this.t.instant('planning.skip.' + (r.skipReason ?? 'other'), { n: r.skipped.length });
    this.snack.open(msg, this.t.instant('common.close'), { duration: r.skipped.length ? 8000 : 3000 });
  }
}
