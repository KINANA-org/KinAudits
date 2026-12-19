import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { LookupItem } from '../master/master.service';

/** PLN-130: execution statuses (statusTypeId 2). */
export const ExecutionStatus = { Pending: 21, InProgress: 22, Done: 23, Error: 24 } as const;
/** PLN-120: how an execution's reporting window is chosen. */
export const Interval = { Periods: 1, Schedules: 2, Dates: 3 } as const;
/** Report types users may create (PLN-172/173); every other type is a system report. */
export const ReportType = { Percentage: 7, Sum: 8 } as const;

export interface ExecutionListItem {
  executionId: number; executionName: string; executionNameEn: string; campaignId: number; campaignName: string; intervalTypeId: number;
  fromPeriodId?: number | null; toPeriodId?: number | null; fromPeriodName?: string | null; toPeriodName?: string | null;
  fromScheduleId?: number | null; toScheduleId?: number | null; fromScheduleName?: string | null; toScheduleName?: string | null;
  fromDate?: string | null; toDate?: string | null; executionStartTime: string; executionEndTime?: string | null;
  statusId: number; statusName: string; canEdit: boolean; canRun: boolean; canDownload: boolean;
  campaignNameEn?: string | null; fromPeriodNameEn?: string | null; toPeriodNameEn?: string | null;
  fromScheduleNameEn?: string | null; toScheduleNameEn?: string | null;
}
export interface ExecutionDetail {
  executionId: number; executionName: string; executionNameEn: string; dealId: number; campaignId: number; campaignName: string; campaignNameEn: string;
  intervalTypeId: number; fromPeriodId?: number | null; toPeriodId?: number | null; fromScheduleId?: number | null; toScheduleId?: number | null;
  fromDate?: string | null; toDate?: string | null; executionStartTime: string; executionEndTime?: string | null; statusId: number; statusName: string;
  isAutomatic?: boolean | null; isPublished: boolean; isActive: boolean; headerNotes?: string | null; remarks?: string | null;
  windowStart?: string | null; windowEnd?: string | null;
}
export interface ExecutionRequest {
  campaignId: number | null; intervalTypeId: number;
  fromPeriodId?: number | null; toPeriodId?: number | null; fromScheduleId?: number | null; toScheduleId?: number | null;
  fromDate?: string | null; toDate?: string | null; headerNotes?: string | null; remarks?: string | null;
}
export interface ScheduleOption { scheduleId: number; year: number; month: number; name: string; nameAr: string }
export interface ExecutionOptions { intervalTypes: LookupItem[]; statuses: LookupItem[]; periods: LookupItem[]; schedules: ScheduleOption[] }

export interface ReportListItem {
  reportId: number; reportName: string; reportNameEn: string; reportTypeId: number; reportTypeName: string;
  isAppRecord: boolean; isActive: boolean; remarks: string; canDelete: boolean;
}
export interface ReportQuestionItem { questionId: number; questionText: string; questionTextEn: string; answerFormatId: number; isSecond: boolean }
export interface ReportDetail {
  reportId: number; reportName: string; reportNameEn: string; reportTypeId: number; reportTypeName: string; hasAnswerChoices?: boolean | null;
  isAppRecord: boolean; isDefault: boolean; isActive: boolean; remarks?: string | null; surveyIds: number[]; questions: ReportQuestionItem[];
  numeratorQuestionId?: number | null; denominatorQuestionId?: number | null;
}
export interface ReportOptions { reportTypes: LookupItem[]; surveys: LookupItem[] }

function params(o: Record<string, unknown>): HttpParams {
  let p = new HttpParams();
  for (const [k, v] of Object.entries(o)) if (v !== null && v !== undefined && v !== '') p = p.set(k, String(v));
  return p;
}

/** Client for /api/planning/executions and /api/planning/reports (execution and report definitions). */
@Injectable({ providedIn: 'root' })
export class ExecutionService {
  private readonly http = inject(HttpClient);
  private readonly e = '/api/planning/executions';
  private readonly r = '/api/planning/reports';

  executions(q: { dealId?: number | null; campaignId?: number | null; year?: number | null; month?: number | null; statusId?: number | null }): Observable<ExecutionListItem[]> {
    return this.http.get<ExecutionListItem[]>(this.e, { params: params(q) });
  }
  execution(id: number): Observable<ExecutionDetail> { return this.http.get<ExecutionDetail>(`${this.e}/${id}`); }
  executionOptions(campaignId?: number | null): Observable<ExecutionOptions> {
    return this.http.get<ExecutionOptions>(`${this.e}/options`, { params: params({ campaignId }) });
  }
  saveExecution(id: number | null, body: ExecutionRequest): Observable<unknown> {
    return id === null ? this.http.post(this.e, body) : this.http.put(`${this.e}/${id}`, body);
  }
  deleteExecution(id: number): Observable<void> { return this.http.delete<void>(`${this.e}/${id}`); }

  reports(q: { surveyId?: number | null; search?: string; isActive?: boolean | null; reportTypeId?: number | null }): Observable<ReportListItem[]> {
    return this.http.get<ReportListItem[]>(this.r, { params: params(q) });
  }
  report(id: number): Observable<ReportDetail> { return this.http.get<ReportDetail>(`${this.r}/${id}`); }
  reportOptions(): Observable<ReportOptions> { return this.http.get<ReportOptions>(`${this.r}/options`); }
  candidateQuestions(surveyId: number): Observable<LookupItem[]> {
    return this.http.get<LookupItem[]>(`${this.r}/candidate-questions`, { params: params({ surveyId }) });
  }
  saveSum(id: number | null, body: { surveyId: number | null; reportName: string; reportNameEn: string; remarks?: string | null; questionIds: number[] }): Observable<unknown> {
    return id === null ? this.http.post(`${this.r}/sum`, body) : this.http.put(`${this.r}/${id}/sum`, body);
  }
  savePercentage(id: number | null, body: {
    surveyId: number | null; reportName: string; reportNameEn: string; remarks?: string | null; numeratorQuestionId: number | null; denominatorQuestionId: number | null;
  }): Observable<unknown> {
    return id === null ? this.http.post(`${this.r}/percentage`, body) : this.http.put(`${this.r}/${id}/percentage`, body);
  }
  saveHeader(id: number, body: { reportName: string; reportNameEn: string; isActive: boolean; remarks?: string | null }): Observable<void> {
    return this.http.put<void>(`${this.r}/${id}`, body);
  }
  setReportActive(id: number, active: boolean): Observable<void> { return this.http.patch<void>(`${this.r}/${id}/active`, null, { params: params({ active }) }); }
  deleteReport(id: number): Observable<void> { return this.http.delete<void>(`${this.r}/${id}`); }
}
