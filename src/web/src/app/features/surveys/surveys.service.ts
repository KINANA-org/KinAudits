import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';
import { LookupItem } from '../master/master.service';

export const QuestionType = { MultipleChoice: 1, YesNo: 2 } as const;
export const ManufacturerSurvey = 1;

export interface ChoiceListItem { choiceListId: number; name: string; nameEn?: string | null; isAppRecord: boolean; isActive: boolean; choices: number; questions: number }
export interface ChoiceItem { choiceId?: number | null; text: string; textEn: string }
export interface ChoiceListDetail {
  choiceListId: number; name: string; nameEn?: string | null; remarks?: string | null; isAppRecord: boolean; isActive: boolean;
  choices: ChoiceItem[]; inUse: boolean;
}
export interface ChoiceListRequest { name: string; nameEn: string; remarks?: string | null; choices: ChoiceItem[]; isActive: boolean }

export interface QuestionOptions {
  questionTypes: LookupItem[]; answerFormats: LookupItem[]; choiceLists: LookupItem[]; surveys: LookupItem[]; questions: LookupItem[];
}
export interface QuestionListItem {
  questionId: number; text: string; textEn: string; shortText: string; questionTypeId: number; typeName: string; typeNameEn: string;
  surveyIds: number[]; isCooler: boolean; isAppRecord: boolean; isActive: boolean;
}
export interface QuestionDetail {
  questionId: number; text: string; textEn: string; shortText: string; questionTypeId: number; answerFormatId: number;
  choiceListId?: number | null; dependQuestionId?: number | null; surveyIds: number[]; isCooler: boolean; isAppRecord: boolean;
  isActive: boolean; remarks?: string | null; hasAnswers: boolean;
}
export interface QuestionRequest {
  text: string; textEn: string; shortText: string; questionTypeId: number | null; answerFormatId: number | null;
  choiceListId?: number | null; dependQuestionId?: number | null; surveyIds: number[]; isCooler: boolean; remarks?: string | null; isActive: boolean;
}

function params(q: Record<string, unknown>): HttpParams {
  let p = new HttpParams();
  for (const [k, v] of Object.entries(q)) if (v !== null && v !== undefined && v !== '') p = p.set(k, String(v));
  return p;
}

@Injectable({ providedIn: 'root' })
export class SurveysService {
  private readonly http = inject(HttpClient);
  private readonly lists = '/api/surveys/choice-lists';
  private readonly questions = '/api/surveys/questions';

  choiceLists(q: { search?: string; status?: string }): Observable<ChoiceListItem[]> { return this.http.get<ChoiceListItem[]>(this.lists, { params: params(q) }); }
  choiceList(id: number): Observable<ChoiceListDetail> { return this.http.get<ChoiceListDetail>(`${this.lists}/${id}`); }
  createChoiceList(r: ChoiceListRequest): Observable<unknown> { return this.http.post(this.lists, r); }
  updateChoiceList(id: number, r: ChoiceListRequest): Observable<unknown> { return this.http.put(`${this.lists}/${id}`, r); }
  setChoiceListActive(id: number, active: boolean): Observable<void> { return this.http.patch<void>(`${this.lists}/${id}/active`, null, { params: { active } }); }
  deleteChoiceList(id: number): Observable<void> { return this.http.delete<void>(`${this.lists}/${id}`); }

  questionOptions(): Observable<QuestionOptions> { return this.http.get<QuestionOptions>(`${this.questions}/options`); }
  questionList(q: { search?: string; questionTypeId?: number | null; status?: string }): Observable<QuestionListItem[]> {
    return this.http.get<QuestionListItem[]>(this.questions, { params: params(q) });
  }
  question(id: number): Observable<QuestionDetail> { return this.http.get<QuestionDetail>(`${this.questions}/${id}`); }
  createQuestion(r: QuestionRequest): Observable<unknown> { return this.http.post(this.questions, r); }
  updateQuestion(id: number, r: QuestionRequest): Observable<unknown> { return this.http.put(`${this.questions}/${id}`, r); }
  setQuestionActive(id: number, active: boolean): Observable<void> { return this.http.patch<void>(`${this.questions}/${id}/active`, null, { params: { active } }); }
  deleteQuestion(id: number): Observable<void> { return this.http.delete<void>(`${this.questions}/${id}`); }
}
