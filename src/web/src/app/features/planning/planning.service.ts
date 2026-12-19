import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { LookupItem, Paged } from '../master/master.service';

export const Survey = { Manufacturers: 1, Brands: 3, Products: 4 } as const;
export const VisitStatus = { Pending: 1, Completed: 3 } as const;
export const Chain = { All: -99, AnyChain: -88, NoChain: -77 } as const;

export interface TreeNode { id: number; name: string; nameEn?: string | null; children: TreeNode[]; extra?: string | null }

export interface CampaignListItem {
  campaignId: number; campaignName: string; campaignNameEn: string; dealId: number; dealName: string; dealNameEn?: string;
  customerName: string; isConfigured: boolean; isActive: boolean; districts: number; manufacturers: number; reportSets: number; visits: number;
}
export interface CampaignScope { districtIds: number[]; manufacturerIds: number[]; brandIds: number[]; productIds: number[] }
export interface ReportSetItem {
  reportSetId: number; surveyId: number; reportId: number; reportName: string; reportNameEn?: string; reportSetName: string; reportSetNameEn: string;
  chainId?: number | null; outletTypeId?: number | null; answer?: string | null; calculationMethodId?: number | null;
  presentationFormId?: number | null; groupedBy?: number | null; headerGroupedBy?: number | null; headerNotes?: string | null;
  entityIds: number[]; questionLinks: number;
}
export interface PeriodItem { periodId: number; periodName: string; periodNameEn: string; fromDate: string; toDate: string; isActive: boolean; executions: number }
export interface CampaignDetail {
  campaignId: number; dealId: number; dealName: string; dealNameEn?: string; customerId: number; campaignName: string; campaignNameEn: string;
  remarks?: string | null; isConfigured: boolean; isActive: boolean; isPublished: boolean;
  scope: CampaignScope; reportSets: ReportSetItem[]; periods: PeriodItem[]; exportFormatIds: number[];
}
export interface ScopeOptions { cities: TreeNode[]; manufacturers: TreeNode[] }
export interface ReportOption {
  reportId: number; reportName: string; reportNameEn: string; reportTypeId: number; hasAnswerChoices: boolean; answers: LookupItem[]; questionCount: number;
}
export interface ReportSetOptions {
  reports: ReportOption[]; calculationMethods: LookupItem[]; presentationForms: LookupItem[]; chains: LookupItem[]; outletTypes: LookupItem[];
  exportFormats: LookupItem[];
}
export interface ReportSetRequest {
  surveyId: number; reportId: number; reportSetName: string; reportSetNameEn: string; chainId?: number | null; outletTypeId?: number | null;
  answer?: string | null; calculationMethodId?: number | null; presentationFormId?: number | null; groupedBy?: number | null;
  headerGroupedBy?: number | null; headerNotes?: string | null; entityIds: number[];
}

export interface PlanVisit {
  visitId: number; outletId: number; outletName: string; outletNameEn?: string; visitFreqNo: number; statusId: number; statusName: string;
  statusNameEn?: string; assignedDate: string; campaigns: LookupItem[];
}
export interface SurveyorPlan {
  scheduleId?: number | null; scheduleActive: boolean; total: number; completed: number;
  districts: { districtId: number; districtName: string; districtNameEn?: string; visits: PlanVisit[] }[];
}
export interface PlanOutlet { outletId: number; outletName: string; outletNameEn?: string; address?: string; outletTypeName: string; chainName?: string; assigned: boolean }
export interface OutletDistrict { districtId: number; districtName: string; districtNameEn?: string; assigned: number; outlets: PlanOutlet[] }
export interface BulkResult { done: number; skipped: number[]; skipReason?: string | null }

export interface VisitReviewRow {
  visitId: number; employeeName: string; outletName: string; outletNameEn?: string; cityName: string; regionName: string; districtName: string;
  outletTypeName: string; chainName?: string; statusId: number; statusName: string; statusNameEn?: string; visitFreqNo: number;
  year: number; month: number; startTime?: string | null; endTime?: string | null;
}
export interface VisitAnswer { group: string; entity: string; entityEn?: string; question: string; questionEn?: string; answer: string; answerEn?: string; coolerNo?: number | null }
export interface VisitDetailView {
  visit: VisitReviewRow; outletAddress?: string; campaigns: LookupItem[]; startLatitude?: number | null; startLongitude?: number | null;
  endLatitude?: number | null; endLongitude?: number | null; surveyorComments?: string | null; answers: VisitAnswer[];
}

function params(o: Record<string, unknown>): HttpParams {
  let p = new HttpParams();
  for (const [k, v] of Object.entries(o)) if (v !== null && v !== undefined && v !== '') p = p.set(k, String(v));
  return p;
}

/** Client for /api/planning (campaign wizard, visit planning, visit review). */
@Injectable({ providedIn: 'root' })
export class PlanningService {
  private readonly http = inject(HttpClient);
  private readonly c = '/api/planning/campaigns';
  private readonly v = '/api/planning/visits';

  campaigns(q: { dealId?: number | null; search?: string; status?: string }): Observable<CampaignListItem[]> {
    return this.http.get<CampaignListItem[]>(this.c, { params: params(q) });
  }
  campaign(id: number): Observable<CampaignDetail> { return this.http.get<CampaignDetail>(`${this.c}/${id}`); }
  createCampaign(body: { dealId: number; campaignName: string; campaignNameEn: string; remarks?: string }): Observable<{ campaignId: number }> {
    return this.http.post<{ campaignId: number }>(this.c, body);
  }
  updateCampaign(id: number, body: { dealId: number; campaignName: string; campaignNameEn: string; remarks?: string | null }): Observable<void> {
    return this.http.put<void>(`${this.c}/${id}`, body);
  }
  setCampaignActive(id: number, active: boolean): Observable<void> { return this.http.patch<void>(`${this.c}/${id}/active`, null, { params: params({ active }) }); }
  deleteCampaign(id: number): Observable<void> { return this.http.delete<void>(`${this.c}/${id}`); }

  scopeOptions(): Observable<ScopeOptions> { return this.http.get<ScopeOptions>(`${this.c}/scope-options`); }
  saveScope(id: number, scope: CampaignScope): Observable<{ scope: CampaignScope; districtsKeptBecauseVisited: number[] }> {
    return this.http.put<{ scope: CampaignScope; districtsKeptBecauseVisited: number[] }>(`${this.c}/${id}/scope`, scope);
  }

  reportSetOptions(surveyId: number): Observable<ReportSetOptions> {
    return this.http.get<ReportSetOptions>(`${this.c}/report-set-options`, { params: params({ surveyId }) });
  }
  saveReportSet(id: number, reportSetId: number | null, body: ReportSetRequest): Observable<{ reportSetId: number; capExceeded: string[] }> {
    return reportSetId === null
      ? this.http.post<{ reportSetId: number; capExceeded: string[] }>(`${this.c}/${id}/report-sets`, body)
      : this.http.put<{ reportSetId: number; capExceeded: string[] }>(`${this.c}/${id}/report-sets/${reportSetId}`, body);
  }
  deleteReportSet(id: number, reportSetId: number): Observable<void> { return this.http.delete<void>(`${this.c}/${id}/report-sets/${reportSetId}`); }

  savePeriod(id: number, periodId: number | null, body: { periodName: string; periodNameEn: string; fromDate: string; toDate: string; remarks?: string | null }): Observable<unknown> {
    return periodId === null ? this.http.post(`${this.c}/${id}/periods`, body) : this.http.put(`${this.c}/${id}/periods/${periodId}`, body);
  }
  deletePeriod(id: number, periodId: number): Observable<void> { return this.http.delete<void>(`${this.c}/${id}/periods/${periodId}`); }
  configure(id: number, exportFormatIds: number[]): Observable<void> { return this.http.post<void>(`${this.c}/${id}/configure`, { exportFormatIds }); }

  surveyors(): Observable<LookupItem[]> { return this.http.get<LookupItem[]>(`${this.v}/surveyors`); }
  campaignOptions(dealId?: number | null): Observable<LookupItem[]> { return this.http.get<LookupItem[]>(`${this.v}/campaign-options`, { params: params({ dealId }) }); }
  plan(employeeId: number, year: number, month: number): Observable<SurveyorPlan> {
    return this.http.get<SurveyorPlan>(`${this.v}/plan`, { params: params({ employeeId, year, month }) });
  }
  outlets(q: { year: number; month: number; districtId: number; outletTypeId?: number | null; chainId?: number | null; name?: string }): Observable<OutletDistrict[]> {
    return this.http.get<OutletDistrict[]>(`${this.v}/outlets`, { params: params(q) });
  }
  assign(body: { employeeId: number; year: number; month: number; campaignId: number; outletIds: number[] }): Observable<BulkResult> {
    return this.http.post<BulkResult>(`${this.v}/assign`, body);
  }
  removeVisits(visitIds: number[]): Observable<BulkResult> { return this.http.post<BulkResult>(`${this.v}/remove`, { visitIds }); }
  reassign(visitIds: number[], employeeId: number): Observable<BulkResult> { return this.http.post<BulkResult>(`${this.v}/reassign`, { visitIds, employeeId }); }
  copy(visitIds: number[], year: number, month: number): Observable<BulkResult> { return this.http.post<BulkResult>(`${this.v}/copy`, { visitIds, year, month }); }
  addCampaign(visitIds: number[], campaignId: number): Observable<BulkResult> { return this.http.post<BulkResult>(`${this.v}/campaigns/add`, { visitIds, campaignId }); }
  removeCampaign(visitIds: number[], campaignId: number): Observable<BulkResult> { return this.http.post<BulkResult>(`${this.v}/campaigns/remove`, { visitIds, campaignId }); }

  review(q: Record<string, unknown>): Observable<Paged<VisitReviewRow>> { return this.http.get<Paged<VisitReviewRow>>(`${this.v}/review`, { params: params(q) }); }
  visit(id: number): Observable<VisitDetailView> { return this.http.get<VisitDetailView>(`${this.v}/${id}`); }
}
