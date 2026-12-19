import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface NamedOption { id: number; name: string; nameEn?: string | null }
export interface DoorOption { value: string; doors: number }
export interface DashboardOptions {
  reportIds: number[]; cities: NamedOption[]; categories: NamedOption[]; doors: DoorOption[]; defaultFrom: string; defaultTo: string;
}
export interface PortalContext { isAdmin: boolean; customerId?: number | null; customerName?: string | null; customerNameEn?: string | null; userName: string }

/** Location grouping (RPT-022/023): one aggregated row, one row per city, or one row per region of a city. */
export type LocationMode = 'All' | 'Cities' | 'City';

export interface PivotRequest {
  reportId: number; location: LocationMode; cityId?: number | null; categoryId?: number | null; packUseId?: number | null;
  doors?: string | null; calculation: 'Percentage' | 'Number'; from?: string | null; to?: string | null; executionId?: number | null;
}
export interface PivotColumn { id: number; lines: string[]; linesAr: string[] }
export interface PivotRow { locationId: number; locationName: string; locationNameEn: string; outletCount?: number | null; values: Record<string, number | null> }
export interface PivotResult { template: 'availability' | 'coolers' | 'topshop'; valueKind: 'percent' | 'count' | 'sum'; questionText?: string | null; columns: PivotColumn[]; rows: PivotRow[] }

export interface ExecutionCard {
  executionId: number; dealId: number; campaignName: string; campaignNameEn: string; title: string; titleEn: string;
  mode: number; start: string; end: string; generatedAt?: string | null;
  cities: number; regions: number; districts: number; outlets: number; reports: number;
}
export interface ExecutionOverview { execution: ExecutionCard; options: DashboardOptions }

/** Dashboard report types in legacy order (RPT-026); -200 is the synthetic coolers report. */
export const PortalReports = { Availability: 89, Coolers: -200 } as const;

@Injectable({ providedIn: 'root' })
export class ClientPortalService {
  private readonly http = inject(HttpClient);
  private readonly base = '/api/client';

  context(): Observable<PortalContext> { return this.http.get<PortalContext>(`${this.base}/context`); }
  options(): Observable<DashboardOptions> { return this.http.get<DashboardOptions>(`${this.base}/dashboard/options`); }
  pivot(r: PivotRequest): Observable<PivotResult> { return this.http.post<PivotResult>(`${this.base}/dashboard/pivot`, r); }
  export(r: PivotRequest, title: string[], arabic: boolean): Observable<Blob> {
    return this.http.post(`${this.base}/dashboard/export`, { pivot: r, title, arabic }, { responseType: 'blob' });
  }
  deals(): Observable<NamedOption[]> { return this.http.get<NamedOption[]>(`${this.base}/deals`); }
  executions(dealId?: number | null): Observable<ExecutionCard[]> {
    const params = dealId ? new HttpParams().set('dealId', dealId) : undefined;
    return this.http.get<ExecutionCard[]>(`${this.base}/executions`, { params });
  }
  execution(id: number): Observable<ExecutionOverview> { return this.http.get<ExecutionOverview>(`${this.base}/executions/${id}`); }
}
