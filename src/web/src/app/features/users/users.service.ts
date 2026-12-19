import { HttpClient, HttpParams } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { Observable } from 'rxjs';

export interface RoleOption { id: string; name: string; displayName?: string | null }

export interface EmployeeListItem { employeeId: number; name: string; userName?: string | null; roles: string[]; isActive: boolean; visits: number; isSelf: boolean }
export interface EmployeeDetail {
  employeeId: number; userName: string; name: string; address?: string | null; mobile1?: string | null; mobile2?: string | null;
  email?: string | null; jobTitle?: string | null; hiringDate?: string | null; roleIds: string[]; isActive: boolean; remarks?: string | null;
}
export interface EmployeeRequest {
  userName: string; password?: string | null; confirmPassword?: string | null; name: string; address?: string | null;
  mobile1?: string | null; mobile2?: string | null; email?: string | null; jobTitle?: string | null; hiringDate?: string | null;
  roleIds: string[]; remarks?: string | null; isActive: boolean;
}

export interface CustomerUserListItem { customerUserId: number; fullName: string; customerId: number; customerName: string; userName: string; isActive: boolean }
export interface CustomerUserDetail {
  customerUserId: number; customerId: number; userName: string; fullName: string; mobile1: string; mobile2?: string | null;
  email: string; jobTitle?: string | null; isActive: boolean; remarks?: string | null;
}
export interface CustomerUserRequest {
  customerId: number | null; userName: string; password?: string | null; confirmPassword?: string | null; fullName: string;
  mobile1: string; mobile2?: string | null; email: string; jobTitle?: string | null; remarks?: string | null; isActive: boolean;
}

export type UserKind = 'employees' | 'customer-users';

function params(q: Record<string, unknown>): HttpParams {
  let p = new HttpParams();
  for (const [k, v] of Object.entries(q)) if (v !== null && v !== undefined && v !== '') p = p.set(k, String(v));
  return p;
}

@Injectable({ providedIn: 'root' })
export class UsersService {
  private readonly http = inject(HttpClient);
  private readonly base = '/api/users';

  roles(): Observable<RoleOption[]> { return this.http.get<RoleOption[]>(`${this.base}/employees/roles`); }

  employees(q: { search?: string; roleId?: string | null; status?: string }): Observable<EmployeeListItem[]> {
    return this.http.get<EmployeeListItem[]>(`${this.base}/employees`, { params: params(q) });
  }
  employee(id: number): Observable<EmployeeDetail> { return this.http.get<EmployeeDetail>(`${this.base}/employees/${id}`); }
  createEmployee(r: EmployeeRequest): Observable<{ employeeId: number }> { return this.http.post<{ employeeId: number }>(`${this.base}/employees`, r); }
  updateEmployee(id: number, r: EmployeeRequest): Observable<void> { return this.http.put<void>(`${this.base}/employees/${id}`, r); }

  customerUsers(q: { search?: string; customerId?: number | null; status?: string }): Observable<CustomerUserListItem[]> {
    return this.http.get<CustomerUserListItem[]>(`${this.base}/customer-users`, { params: params(q) });
  }
  customerUser(id: number): Observable<CustomerUserDetail> { return this.http.get<CustomerUserDetail>(`${this.base}/customer-users/${id}`); }
  createCustomerUser(r: CustomerUserRequest): Observable<{ customerUserId: number }> {
    return this.http.post<{ customerUserId: number }>(`${this.base}/customer-users`, r);
  }
  updateCustomerUser(id: number, r: CustomerUserRequest): Observable<void> { return this.http.put<void>(`${this.base}/customer-users/${id}`, r); }

  setActive(kind: UserKind, id: number, active: boolean): Observable<void> {
    return this.http.patch<void>(`${this.base}/${kind}/${id}/active`, null, { params: { active } });
  }
  remove(kind: UserKind, id: number): Observable<void> { return this.http.delete<void>(`${this.base}/${kind}/${id}`); }
  resetPassword(kind: UserKind, id: number, password: string, confirmPassword: string): Observable<void> {
    return this.http.post<void>(`${this.base}/${kind}/${id}/reset-password`, { password, confirmPassword });
  }
}
