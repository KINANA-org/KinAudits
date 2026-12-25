import { inject } from '@angular/core';
import { Router, Routes } from '@angular/router';
import { AuthService, Roles } from './core/auth/auth.service';
import { authGuard, guestGuard, roleGuard } from './core/auth/guards';

const backOffice = [Roles.Admins, Roles.Operator];

export const routes: Routes = [
  { path: 'login', canActivate: [guestGuard], loadComponent: () => import('./features/auth/login').then((m) => m.Login) },
  {
    path: '',
    canActivate: [authGuard],
    loadComponent: () => import('./layout/shell').then((m) => m.Shell),
    children: [
      { path: '', pathMatch: 'full', redirectTo: () => inject(Router).parseUrl(inject(AuthService).homeUrl()) },
      {
        path: 'dashboard', canActivate: [roleGuard(...backOffice)],
        loadComponent: () => import('./features/dashboard/dashboard').then((m) => m.Dashboard),
      },
      {
        path: 'surveys', canActivate: [roleGuard(...backOffice)],
        children: [
          { path: 'questions', loadComponent: () => import('./features/surveys/questions').then((m) => m.Questions) },
          { path: 'choice-lists', loadComponent: () => import('./features/surveys/choice-lists').then((m) => m.ChoiceLists) },
        ],
      },
      {
        path: 'master/:entity', canActivate: [roleGuard(...backOffice)],
        loadComponent: () => import('./features/master/master-list').then((m) => m.MasterList),
      },
      { path: 'account', loadComponent: () => import('./features/account/change-password').then((m) => m.ChangePassword) },
      {
        path: 'planning', canActivate: [roleGuard(...backOffice)],
        children: [
          { path: 'campaigns', loadComponent: () => import('./features/planning/campaign-list').then((m) => m.CampaignList) },
          { path: 'campaigns/:id', loadComponent: () => import('./features/planning/campaign-wizard').then((m) => m.CampaignWizard) },
          { path: 'plan-visits', loadComponent: () => import('./features/planning/visit-planning').then((m) => m.VisitPlanning) },
          { path: 'visits', loadComponent: () => import('./features/planning/visit-review').then((m) => m.VisitReview) },
          { path: 'outlet-import', loadComponent: () => import('./features/planning/outlet-import').then((m) => m.OutletImport) },
          { path: 'executions', loadComponent: () => import('./features/planning/executions').then((m) => m.Executions) },
          { path: 'report-config', loadComponent: () => import('./features/planning/report-config').then((m) => m.ReportConfig) },
          // Any other planning page is still being ported.
          { path: ':page', loadComponent: () => import('./features/pending/pending').then((m) => m.Pending) },
        ],
      },
      {
        path: 'users', canActivate: [roleGuard(Roles.Admins)],
        children: [
          { path: 'employees', loadComponent: () => import('./features/users/employees').then((m) => m.Employees) },
          { path: 'customer-users', loadComponent: () => import('./features/users/customer-users').then((m) => m.CustomerUsers) },
        ],
      },
      // Back-office reports: surveyors follow-up and the visits log (docs/business-rules 04, RPT-118/119, D-07).
      {
        path: 'reports/viewer', canActivate: [roleGuard(...backOffice)],
        loadComponent: async () => {
          const { loadBoldReports } = await import('./features/reports/bold-reports-loader');
          await loadBoldReports();
          return (await import('./features/reports/report-viewer')).ReportViewer;
        },
      },
      // Survey charts drawn in Angular with Syncfusion from API data (pilot: replaces Manufacturers_YesNo_Chart.rdl).
      {
        path: 'reports/charts/manufacturer-yes-no', canActivate: [roleGuard(...backOffice)],
        loadComponent: () => import('./features/reports/charts/manufacturer-yes-no').then((m) => m.ManufacturerYesNoChart),
      },
      { path: 'reports', canActivate: [roleGuard(...backOffice)], loadComponent: () => import('./features/reports/reports').then((m) => m.Reports) },
      // Client portal (legacy ClientSite/*): customer users see their own customer, admins see every customer (RPT-001/008).
      {
        path: 'client', canActivate: [roleGuard(Roles.Client, Roles.Admins)],
        children: [
          { path: '', pathMatch: 'full', loadComponent: () => import('./features/client/client-portal').then((m) => m.ClientOverview) },
          { path: 'executions', loadComponent: () => import('./features/client/client-portal').then((m) => m.ReadyMade) },
          { path: 'executions/:id', loadComponent: () => import('./features/client/client-portal').then((m) => m.ExecutionView) },
        ],
      },
    ],
  },
  { path: '**', redirectTo: '' },
];
