import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable, map, shareReplay } from 'rxjs';

export type FieldType = 'Text' | 'Multiline' | 'Number' | 'Integer' | 'Bool' | 'Date' | 'Lookup' | 'Email' | 'Phone';

export interface FieldDef {
  name: string;
  type: FieldType;
  label: string;
  labelEn: string;
  required: boolean;
  maxLength?: number;
  lookup?: string;
  dependsOn?: string;
  display?: string;
  inList: boolean;
  inForm: boolean;
  filter: boolean;
  readOnly: boolean;
  virtual: boolean;
  pattern?: string;
  default?: unknown;
  hint?: string;
}

export interface EntityMeta {
  key: string;
  title: string;
  titleEn: string;
  idField: string;
  parentField?: string;
  fields: FieldDef[];
  hasActive: boolean;
  canCreate: boolean;
  canEdit: boolean;
  canDelete: boolean;
  group?: string;
}

export interface LookupItem { id: number; name: string; nameEn?: string }
export interface Paged<T> { items: T[]; total: number; page: number; pageSize: number }
export type Row = Record<string, unknown>;

export interface ListQuery {
  page: number;
  pageSize: number;
  search?: string;
  sort?: string;
  desc?: boolean;
  status: 'all' | 'active' | 'inactive';
  filters: Record<string, unknown>;
}

/** Client for /api/master (generic master-data engine). */
@Injectable({ providedIn: 'root' })
export class MasterService {
  private readonly http = inject(HttpClient);
  private readonly meta$ = this.http.get<EntityMeta[]>('/api/master/meta').pipe(shareReplay(1));

  meta(key: string): Observable<EntityMeta | undefined> {
    return this.meta$.pipe(map((all) => all.find((m) => m.key === key)));
  }

  list(key: string, q: ListQuery): Observable<Paged<Row>> {
    let params = new HttpParams().set('page', q.page).set('pageSize', q.pageSize).set('status', q.status);
    if (q.search) params = params.set('search', q.search);
    if (q.sort) params = params.set('sort', q.sort).set('desc', !!q.desc);
    for (const [k, v] of Object.entries(q.filters)) if (v !== null && v !== undefined && v !== '') params = params.set(`f.${k}`, String(v));
    return this.http.get<Paged<Row>>(`/api/master/${key}`, { params });
  }

  get(key: string, id: number): Observable<Row> {
    return this.http.get<Row>(`/api/master/${key}/${id}`);
  }

  lookup(key: string, parentId?: unknown, all = false): Observable<LookupItem[]> {
    let params = new HttpParams();
    if (parentId !== null && parentId !== undefined && parentId !== '') params = params.set('parentId', String(parentId));
    if (all) params = params.set('all', true);
    return this.http.get<LookupItem[]>(`/api/master/${key}/lookup`, { params });
  }

  save(key: string, id: number | null, body: Row): Observable<unknown> {
    return id === null ? this.http.post(`/api/master/${key}`, body) : this.http.put(`/api/master/${key}/${id}`, body);
  }

  setActive(key: string, id: number, isActive: boolean): Observable<void> {
    return this.http.patch<void>(`/api/master/${key}/${id}/active`, { isActive });
  }

  delete(key: string, id: number): Observable<void> {
    return this.http.delete<void>(`/api/master/${key}/${id}`);
  }
}
