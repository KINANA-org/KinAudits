import { DatePipe } from '@angular/common';
import { Component, computed, effect, inject, input, signal, untracked, viewChildren } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MatButtonModule } from '@angular/material/button';
import { MatButtonToggleModule } from '@angular/material/button-toggle';
import { MatCheckboxModule } from '@angular/material/checkbox';
import { MatDialog } from '@angular/material/dialog';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatIconModule } from '@angular/material/icon';
import { MatInputModule } from '@angular/material/input';
import { MatProgressBarModule } from '@angular/material/progress-bar';
import { MatSelectModule } from '@angular/material/select';
import { MatSnackBar } from '@angular/material/snack-bar';
import { MatTableModule } from '@angular/material/table';
import { MatTabsModule } from '@angular/material/tabs';
import { MatTooltipModule } from '@angular/material/tooltip';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { TranslatePipe, TranslateService } from '@ngx-translate/core';
import { Observable, forkJoin } from 'rxjs';
import { fieldErrors } from '../../core/api/error.interceptor';
import { LanguageService } from '../../core/i18n/language.service';
import { LookupItem, MasterService } from '../master/master.service';
import { CheckTree, TreeSelection } from './check-tree';
import {
  CampaignDetail, PeriodItem, PlanningService, ReportSetItem, ReportSetOptions, ScopeOptions, Survey, TreeNode,
} from './planning.service';
import { ReportSetDialog, ReportSetDialogData, ScopeEntity } from './report-set-dialog';

interface PeriodForm { periodId: number | null; periodName: string; periodNameEn: string; fromDate: string; toDate: string; remarks: string | null }

/** Campaign wizard (legacy AddCampaign.aspx): 1 definition + scope, 2 report sets, 3 periods + export formats. */
@Component({
  selector: 'ra-campaign-wizard',
  imports: [
    FormsModule, DatePipe, RouterLink, TranslatePipe, CheckTree, MatTabsModule, MatFormFieldModule, MatInputModule, MatSelectModule,
    MatButtonModule, MatButtonToggleModule, MatCheckboxModule, MatIconModule, MatTableModule, MatTooltipModule, MatProgressBarModule,
  ],
  template: `
    <div class="page">
      <header class="page-header">
        <div>
          <a mat-button routerLink="/planning/campaigns"><mat-icon>{{ lang.dir() === 'rtl' ? 'arrow_forward' : 'arrow_back' }}</mat-icon>{{ 'nav.campaigns' | translate }}</a>
          <h1>{{ campaignId() ? lang.pick(header.campaignName, header.campaignNameEn) : ('planning.newCampaign' | translate) }}</h1>
          @if (detail(); as d) {
            <p class="muted">
              {{ lang.pick(d.dealName, d.dealNameEn) }} ·
              <span class="status-chip" [class.ok]="d.isConfigured" [class.warn]="!d.isConfigured">{{ (d.isConfigured ? 'planning.ready' : 'planning.draft') | translate }}</span>
            </p>
          }
        </div>
      </header>
      @if (loading()) { <mat-progress-bar mode="indeterminate" /> }

      <mat-tab-group [selectedIndex]="tab()" (selectedIndexChange)="tab.set($event)" animationDuration="150ms" class="card tabs">
        <!-- ============================== 1. definition + scope -->
        <mat-tab [label]="'planning.tabDefinition' | translate">
          <div class="tab">
            <div class="form-grid">
              <mat-form-field>
                <mat-label>{{ 'planning.deal' | translate }}</mat-label>
                <mat-select [(ngModel)]="header.dealId" required>
                  @for (d of deals(); track d.id) { <mat-option [value]="d.id">{{ lang.pick(d.name, d.nameEn) }}</mat-option> }
                </mat-select>
                @if (errors()['dealId']) { <mat-hint class="err">{{ errors()['dealId'] }}</mat-hint> }
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'master.nameAr' | translate }}</mat-label>
                <input matInput [(ngModel)]="header.campaignName" required maxlength="255" dir="rtl" />
                @if (errors()['campaignName']) { <mat-hint class="err">{{ errors()['campaignName'] }}</mat-hint> }
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'master.nameEn' | translate }}</mat-label>
                <input matInput [(ngModel)]="header.campaignNameEn" required maxlength="255" dir="ltr" />
                @if (errors()['campaignNameEn']) { <mat-hint class="err">{{ errors()['campaignNameEn'] }}</mat-hint> }
              </mat-form-field>
              <mat-form-field class="full">
                <mat-label>{{ 'master.remarks' | translate }}</mat-label>
                <textarea matInput [(ngModel)]="header.remarks" rows="2" maxlength="255"></textarea>
              </mat-form-field>
            </div>

            @if (scopeOptions(); as o) {
              <div class="grid grid-2 scope">
                <section>
                  <h3><mat-icon>map</mat-icon>{{ 'planning.where' | translate }} <span class="muted">({{ geo()[2]?.size ?? 0 }})</span></h3>
                  <p class="muted small">{{ 'planning.whereHint' | translate }}</p>
                  <ra-check-tree [nodes]="o.cities" mode="leaves" [(selection)]="geo" />
                </section>
                <section>
                  <h3><mat-icon>inventory_2</mat-icon>{{ 'planning.what' | translate }}
                    <span class="muted">({{ products()[0]?.size ?? 0 }} / {{ products()[1]?.size ?? 0 }} / {{ products()[2]?.size ?? 0 }})</span></h3>
                  <p class="muted small">{{ 'planning.whatHint' | translate }}</p>
                  <ra-check-tree [nodes]="o.manufacturers" mode="chain" [(selection)]="products" />
                  @if (errors()['manufacturerIds']) { <p class="err">{{ errors()['manufacturerIds'] }}</p> }
                </section>
              </div>
            }
            <div class="actions-bar">
              <span class="spacer"></span>
              <button mat-stroked-button (click)="saveDefinition(false)" [disabled]="busy()">{{ 'common.save' | translate }}</button>
              <button mat-flat-button (click)="saveDefinition(true)" [disabled]="busy()">{{ 'planning.saveNext' | translate }}</button>
            </div>
          </div>
        </mat-tab>

        <!-- ============================== 2. report sets -->
        <mat-tab [label]="'planning.tabReportSets' | translate" [disabled]="!campaignId()">
          <div class="tab">
            <div class="toolbar">
              <mat-button-toggle-group [ngModel]="surveyId()" (ngModelChange)="surveyId.set($event)" hideSingleSelectionIndicator>
                <mat-button-toggle [value]="survey.Manufacturers">{{ 'planning.manufacturers' | translate }} ({{ countSets(survey.Manufacturers) }})</mat-button-toggle>
                <mat-button-toggle [value]="survey.Brands">{{ 'planning.brands' | translate }} ({{ countSets(survey.Brands) }})</mat-button-toggle>
                <mat-button-toggle [value]="survey.Products">{{ 'planning.products' | translate }} ({{ countSets(survey.Products) }})</mat-button-toggle>
              </mat-button-toggle-group>
              <span class="spacer"></span>
              <button mat-flat-button (click)="openSet()"><mat-icon>add</mat-icon>{{ 'planning.addSet' | translate }}</button>
            </div>
            <div class="table-wrap">
              <table mat-table [dataSource]="sets()">
                <ng-container matColumnDef="name">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.reportSet' | translate }}</th>
                  <td mat-cell *matCellDef="let s">{{ lang.pick(s.reportSetName, s.reportSetNameEn) }}</td>
                </ng-container>
                <ng-container matColumnDef="report">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.report' | translate }}</th>
                  <td mat-cell *matCellDef="let s">{{ lang.pick(s.reportName, s.reportNameEn) }}</td>
                </ng-container>
                <ng-container matColumnDef="entities">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.items' | translate }}</th>
                  <td mat-cell *matCellDef="let s">{{ s.entityIds.length }}</td>
                </ng-container>
                <ng-container matColumnDef="links">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.questionLinks' | translate }}</th>
                  <td mat-cell *matCellDef="let s">{{ s.questionLinks }}</td>
                </ng-container>
                <ng-container matColumnDef="actions">
                  <th mat-header-cell *matHeaderCellDef></th>
                  <td mat-cell *matCellDef="let s" class="actions">
                    <button mat-icon-button (click)="openSet(s)" [matTooltip]="'common.edit' | translate"><mat-icon>edit</mat-icon></button>
                    <button mat-icon-button (click)="openSet(s, true)" [matTooltip]="'planning.copySet' | translate"><mat-icon>content_copy</mat-icon></button>
                    <button mat-icon-button (click)="deleteSet(s)" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
                  </td>
                </ng-container>
                <tr mat-header-row *matHeaderRowDef="setCols"></tr>
                <tr mat-row *matRowDef="let r; columns: setCols"></tr>
                <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="setCols.length">{{ 'planning.noSets' | translate }}</td></tr>
              </table>
            </div>
            <div class="actions-bar">
              <span class="spacer"></span>
              <button mat-flat-button (click)="tab.set(2)" [disabled]="!detail()?.reportSets?.length">{{ 'planning.next' | translate }}</button>
            </div>
          </div>
        </mat-tab>

        <!-- ============================== 3. periods + export formats -->
        <mat-tab [label]="'planning.tabPeriods' | translate" [disabled]="!campaignId()">
          <div class="tab">
            <h3>{{ 'planning.periods' | translate }}</h3>
            <div class="form-grid period-form">
              <mat-form-field>
                <mat-label>{{ 'master.nameAr' | translate }}</mat-label>
                <input matInput [(ngModel)]="period.periodName" maxlength="255" dir="rtl" />
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'master.nameEn' | translate }}</mat-label>
                <input matInput [(ngModel)]="period.periodNameEn" maxlength="255" dir="ltr" />
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.from' | translate }}</mat-label>
                <input matInput type="date" [(ngModel)]="period.fromDate" />
              </mat-form-field>
              <mat-form-field>
                <mat-label>{{ 'planning.to' | translate }}</mat-label>
                <input matInput type="date" [(ngModel)]="period.toDate" [min]="period.fromDate" />
                @if (errors()['toDate']) { <mat-hint class="err">{{ errors()['toDate'] }}</mat-hint> }
              </mat-form-field>
              <div class="period-actions">
                @if (period.periodId) { <button mat-button (click)="resetPeriod()">{{ 'common.cancel' | translate }}</button> }
                <button mat-flat-button (click)="savePeriod()" [disabled]="busy() || !period.periodName || !period.periodNameEn || !period.fromDate || !period.toDate">
                  <mat-icon>{{ period.periodId ? 'save' : 'add' }}</mat-icon>{{ (period.periodId ? 'common.save' : 'common.add') | translate }}
                </button>
              </div>
            </div>
            <div class="table-wrap">
              <table mat-table [dataSource]="detail()?.periods ?? []">
                <ng-container matColumnDef="name">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.period' | translate }}</th>
                  <td mat-cell *matCellDef="let p">{{ lang.pick(p.periodName, p.periodNameEn) }}</td>
                </ng-container>
                <ng-container matColumnDef="from">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.from' | translate }}</th>
                  <td mat-cell *matCellDef="let p">{{ p.fromDate | date: 'dd/MM/yyyy' }}</td>
                </ng-container>
                <ng-container matColumnDef="to">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.to' | translate }}</th>
                  <td mat-cell *matCellDef="let p">{{ p.toDate | date: 'dd/MM/yyyy' }}</td>
                </ng-container>
                <ng-container matColumnDef="executions">
                  <th mat-header-cell *matHeaderCellDef>{{ 'planning.executions' | translate }}</th>
                  <td mat-cell *matCellDef="let p">{{ p.executions }}</td>
                </ng-container>
                <ng-container matColumnDef="actions">
                  <th mat-header-cell *matHeaderCellDef></th>
                  <td mat-cell *matCellDef="let p" class="actions">
                    <button mat-icon-button (click)="editPeriod(p)" [matTooltip]="'common.edit' | translate"><mat-icon>edit</mat-icon></button>
                    <button mat-icon-button (click)="deletePeriod(p)" [disabled]="p.executions > 0" [matTooltip]="'common.delete' | translate"><mat-icon>delete</mat-icon></button>
                  </td>
                </ng-container>
                <tr mat-header-row *matHeaderRowDef="periodCols"></tr>
                <tr mat-row *matRowDef="let r; columns: periodCols"></tr>
                <tr class="mat-row" *matNoDataRow><td class="no-data" [attr.colspan]="periodCols.length">{{ 'common.noData' | translate }}</td></tr>
              </table>
            </div>

            <h3>{{ 'planning.exportFormats' | translate }}</h3>
            <div class="formats">
              @for (f of formats(); track f.id; let first = $first) {
                <mat-checkbox [checked]="first || chosenFormats().has(f.id)" [disabled]="first" (change)="toggleFormat(f.id, $event.checked)">
                  {{ lang.pick(f.name, f.nameEn) }}
                </mat-checkbox>
              }
            </div>
            <div class="actions-bar">
              <span class="spacer"></span>
              <button mat-flat-button (click)="finish()" [disabled]="busy()"><mat-icon>task_alt</mat-icon>{{ 'planning.finish' | translate }}</button>
            </div>
          </div>
        </mat-tab>
      </mat-tab-group>
    </div>
  `,
  styles: `
    .page-header a[mat-button] { margin-inline-start: -12px; }
    .tabs { padding: 0; overflow: hidden; }
    .tab { padding: 20px; }
    .scope { margin-top: 8px; }
    .scope h3, .tab h3 { display: flex; align-items: center; gap: 8px; margin: 8px 0 4px; }
    .small { font-size: 12px; margin: 0 0 8px; }
    .actions-bar { display: flex; gap: 12px; margin-top: 20px; }
    .toolbar { display: flex; align-items: center; gap: 12px; margin-bottom: 12px; flex-wrap: wrap; }
    table { width: 100%; }
    .actions { white-space: nowrap; text-align: end; }
    .no-data { padding: 24px; text-align: center; opacity: .7; }
    .err { color: var(--mat-sys-error); }
    .period-form { align-items: start; }
    .period-actions { display: flex; gap: 8px; align-items: center; min-height: 56px; }
    .formats { display: flex; flex-wrap: wrap; gap: 24px; }
  `,
})
export class CampaignWizard {
  /** Route param: a campaign id or "new". */
  readonly id = input.required<string>();

  protected readonly lang = inject(LanguageService);
  private readonly api = inject(PlanningService);
  private readonly master = inject(MasterService);
  private readonly dialog = inject(MatDialog);
  private readonly snack = inject(MatSnackBar);
  private readonly t = inject(TranslateService);
  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly trees = viewChildren(CheckTree);

  protected readonly survey = Survey;
  protected readonly setCols = ['name', 'report', 'entities', 'links', 'actions'];
  protected readonly periodCols = ['name', 'from', 'to', 'executions', 'actions'];

  protected readonly campaignId = signal<number | null>(null);
  protected readonly detail = signal<CampaignDetail | null>(null);
  protected readonly deals = signal<LookupItem[]>([]);
  protected readonly scopeOptions = signal<ScopeOptions | null>(null);
  protected readonly formats = signal<LookupItem[]>([]);
  protected readonly chosenFormats = signal(new Set<number>());
  protected readonly geo = signal<TreeSelection>([]);
  protected readonly products = signal<TreeSelection>([]);
  protected readonly tab = signal(0);
  protected readonly surveyId = signal<number>(Survey.Manufacturers);
  protected readonly loading = signal(false);
  protected readonly busy = signal(false);
  protected readonly errors = signal<Record<string, string>>({});
  private readonly setOptions = new Map<number, ReportSetOptions>();

  protected header = { dealId: 0, campaignName: '', campaignNameEn: '', remarks: null as string | null };
  protected period: PeriodForm = this.emptyPeriod();

  protected readonly sets = computed(() => (this.detail()?.reportSets ?? []).filter((s) => s.surveyId === this.surveyId()));

  constructor() {
    this.master.lookup('deals', null, true).subscribe((d) => this.deals.set(d));
    this.api.reportSetOptions(Survey.Manufacturers).subscribe((o) => { this.setOptions.set(Survey.Manufacturers, o); this.formats.set(o.exportFormats); });

    effect(() => {
      const raw = this.id();
      untracked(() => {
        const id = raw === 'new' ? null : Number(raw);
        this.campaignId.set(id);
        const dealId = Number(this.route.snapshot.queryParamMap.get('dealId'));
        if (!id && dealId) this.header.dealId = dealId;
        this.load();
      });
    });
  }

  private load(): void {
    this.loading.set(true);
    const id = this.campaignId();
    const scope$ = this.scopeOptions() ? null : this.api.scopeOptions();
    forkJoin({ options: scope$ ?? [this.scopeOptions()!], detail: id ? this.api.campaign(id) : [null] }).subscribe({
      next: ({ options, detail }) => {
        this.scopeOptions.set(options);
        if (detail) this.applyDetail(detail);
        this.loading.set(false);
        setTimeout(() => this.trees().forEach((t) => t.expandSelected()));
      },
      error: () => this.loading.set(false),
    });
  }

  private applyDetail(d: CampaignDetail): void {
    this.detail.set(d);
    this.header = { dealId: d.dealId, campaignName: d.campaignName, campaignNameEn: d.campaignNameEn, remarks: d.remarks ?? null };
    this.geo.set([new Set(), new Set(), new Set(d.scope.districtIds)]);
    this.products.set([new Set(d.scope.manufacturerIds), new Set(d.scope.brandIds), new Set(d.scope.productIds)]);
    this.chosenFormats.set(new Set(d.exportFormatIds));
  }

  private reloadDetail(): void {
    const id = this.campaignId();
    if (id) this.api.campaign(id).subscribe((d) => this.applyDetail(d));
  }

  // ------------------------------------------------------------ tab 1

  /** PLN-024..033: header, then scope. Removing scope items also removes their question links, so confirm first (PLN-028). */
  protected saveDefinition(next: boolean): void {
    const scope = {
      districtIds: [...(this.geo()[2] ?? [])],
      manufacturerIds: [...(this.products()[0] ?? [])],
      brandIds: [...(this.products()[1] ?? [])],
      productIds: [...(this.products()[2] ?? [])],
    };
    const d = this.detail();
    if (d) {
      const removed = d.scope.manufacturerIds.filter((x) => !scope.manufacturerIds.includes(x)).length
        + d.scope.brandIds.filter((x) => !scope.brandIds.includes(x)).length
        + d.scope.productIds.filter((x) => !scope.productIds.includes(x)).length;
      if (removed && !confirm(this.t.instant('planning.confirmScopeRemoval', { n: removed }))) return;
    }
    this.errors.set({});
    this.busy.set(true);
    const id = this.campaignId();
    const header$: Observable<{ campaignId: number } | void> = id
      ? this.api.updateCampaign(id, this.header)
      : this.api.createCampaign({ ...this.header, remarks: this.header.remarks ?? undefined });
    header$.subscribe({
      next: (r) => {
        const cid = id ?? (r as { campaignId: number }).campaignId;
        this.api.saveScope(cid, scope).subscribe({
          next: (res) => {
            this.busy.set(false);
            this.snack.open(
              res.districtsKeptBecauseVisited.length ? this.t.instant('planning.districtsKept', { n: res.districtsKeptBecauseVisited.length }) : this.t.instant('common.saved'),
              undefined, { duration: 3500 });
            if (!id) { this.router.navigate(['/planning/campaigns', cid], { replaceUrl: true }); if (next) this.tab.set(1); return; }
            this.reloadDetail();
            if (next) this.tab.set(1);
          },
          error: (e) => { this.busy.set(false); this.errors.set(fieldErrors(e)); if (!id) this.router.navigate(['/planning/campaigns', cid], { replaceUrl: true }); },
        });
      },
      error: (e) => { this.busy.set(false); this.errors.set(fieldErrors(e)); },
    });
  }

  // ------------------------------------------------------------ tab 2

  protected countSets(surveyId: number): number { return (this.detail()?.reportSets ?? []).filter((s) => s.surveyId === surveyId).length; }

  private scopeEntities(surveyId: number): ScopeEntity[] {
    const d = this.detail();
    const o = this.scopeOptions();
    if (!d || !o) return [];
    const out: ScopeEntity[] = [];
    for (const m of o.manufacturers) {
      if (surveyId === Survey.Manufacturers && d.scope.manufacturerIds.includes(m.id)) out.push({ id: m.id, name: m.name, nameEn: m.nameEn });
      for (const b of m.children) {
        if (surveyId === Survey.Brands && d.scope.brandIds.includes(b.id)) out.push({ id: b.id, name: b.name, nameEn: b.nameEn, parent: this.lang.pick(m.name, m.nameEn) });
        for (const p of b.children as TreeNode[]) {
          if (surveyId === Survey.Products && d.scope.productIds.includes(p.id)) out.push({ id: p.id, name: p.name, nameEn: p.nameEn, parent: this.lang.pick(b.name, b.nameEn) });
        }
      }
    }
    return out;
  }

  protected openSet(source?: ReportSetItem, copy = false): void {
    const surveyId = this.surveyId();
    const open = (options: ReportSetOptions) => {
      const data: ReportSetDialogData = { campaignId: this.campaignId()!, surveyId, options, entities: this.scopeEntities(surveyId), source, copy };
      this.dialog.open(ReportSetDialog, { data, direction: this.lang.dir(), maxWidth: '95vw' }).afterClosed().subscribe((r?: { capExceeded: string[] }) => {
        if (!r) return;
        if (r.capExceeded.length) alert(this.t.instant('planning.capExceeded', { names: r.capExceeded.join('، ') }));
        else this.snack.open(this.t.instant('common.saved'), undefined, { duration: 2500 });
        this.reloadDetail();
      });
    };
    const cached = this.setOptions.get(surveyId);
    if (cached) open(cached);
    else this.api.reportSetOptions(surveyId).subscribe((o) => { this.setOptions.set(surveyId, o); open(o); });
  }

  protected deleteSet(s: ReportSetItem): void {
    if (!confirm(this.t.instant('master.confirmDelete'))) return;
    this.api.deleteReportSet(this.campaignId()!, s.reportSetId).subscribe(() => this.reloadDetail());
  }

  // ------------------------------------------------------------ tab 3

  private emptyPeriod(): PeriodForm { return { periodId: null, periodName: '', periodNameEn: '', fromDate: '', toDate: '', remarks: null }; }
  protected resetPeriod(): void { this.period = this.emptyPeriod(); }
  protected editPeriod(p: PeriodItem): void {
    this.period = { periodId: p.periodId, periodName: p.periodName, periodNameEn: p.periodNameEn, fromDate: p.fromDate, toDate: p.toDate, remarks: null };
  }

  protected savePeriod(): void {
    this.errors.set({});
    this.busy.set(true);
    const { periodId, ...body } = this.period;
    this.api.savePeriod(this.campaignId()!, periodId, body).subscribe({
      next: () => { this.busy.set(false); this.resetPeriod(); this.reloadDetail(); },
      error: (e) => { this.busy.set(false); this.errors.set(fieldErrors(e)); },
    });
  }

  protected deletePeriod(p: PeriodItem): void {
    if (!confirm(this.t.instant('master.confirmDelete'))) return;
    this.api.deletePeriod(this.campaignId()!, p.periodId).subscribe(() => this.reloadDetail());
  }

  protected toggleFormat(id: number, on: boolean): void {
    const s = new Set(this.chosenFormats());
    if (on) s.add(id); else s.delete(id);
    this.chosenFormats.set(s);
  }

  /** PLN-076: marks the campaign configured and stores the export formats, then returns to the list. */
  protected finish(): void {
    this.busy.set(true);
    this.api.configure(this.campaignId()!, [...this.chosenFormats()]).subscribe({
      next: () => { this.busy.set(false); this.snack.open(this.t.instant('planning.configuredOk'), undefined, { duration: 3000 }); this.router.navigate(['/planning/campaigns']); },
      error: () => this.busy.set(false),
    });
  }
}
