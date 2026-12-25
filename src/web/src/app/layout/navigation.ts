import { Roles } from '../core/auth/auth.service';

export interface NavItem {
  /** translation key */
  label: string;
  icon: string;
  route?: string;
  roles: string[];
  children?: NavItem[];
}

const backOffice = [Roles.Admins, Roles.Operator];
const adminOnly = [Roles.Admins];
const client = [Roles.Client];

/**
 * Mirrors the legacy back-office menu (Admin/*) and client portal menu (ClientSite/*),
 * regrouped by business area.
 */
export const NAVIGATION: NavItem[] = [
  { label: 'nav.dashboard', icon: 'space_dashboard', route: '/dashboard', roles: backOffice },
  { label: 'nav.clientDashboard', icon: 'insights', route: '/client', roles: client },
  { label: 'nav.executionOverview', icon: 'fact_check', route: '/client/executions', roles: client },
  {
    label: 'nav.planning', icon: 'event_note', roles: backOffice, children: [
      { label: 'nav.campaigns', icon: 'campaign', route: '/planning/campaigns', roles: backOffice },
      { label: 'nav.deals', icon: 'handshake', route: '/master/deals', roles: backOffice },
      { label: 'nav.schedules', icon: 'calendar_month', route: '/master/schedules', roles: backOffice },
      { label: 'nav.planVisits', icon: 'route', route: '/planning/plan-visits', roles: backOffice },
      { label: 'nav.visitReview', icon: 'rate_review', route: '/planning/visits', roles: backOffice },
      { label: 'nav.executions', icon: 'play_circle', route: '/planning/executions', roles: backOffice },
    ],
  },
  {
    label: 'nav.outlets', icon: 'storefront', roles: backOffice, children: [
      { label: 'nav.outletList', icon: 'store', route: '/master/outlets', roles: backOffice },
      { label: 'nav.outletImport', icon: 'upload_file', route: '/planning/outlet-import', roles: backOffice },
      { label: 'nav.chains', icon: 'link', route: '/master/chains', roles: backOffice },
      { label: 'nav.cities', icon: 'location_city', route: '/master/cities', roles: backOffice },
      { label: 'nav.regions', icon: 'map', route: '/master/regions', roles: backOffice },
      { label: 'nav.districts', icon: 'pin_drop', route: '/master/districts', roles: backOffice },
    ],
  },
  {
    label: 'nav.catalog', icon: 'inventory_2', roles: backOffice, children: [
      { label: 'nav.industries', icon: 'factory', route: '/master/industries', roles: backOffice },
      { label: 'nav.segments', icon: 'category', route: '/master/segments', roles: backOffice },
      { label: 'nav.classifications', icon: 'label', route: '/master/classifications', roles: backOffice },
      { label: 'nav.categories', icon: 'account_tree', route: '/master/categories', roles: backOffice },
      { label: 'nav.manufacturers', icon: 'precision_manufacturing', route: '/master/manufacturers', roles: backOffice },
      { label: 'nav.brands', icon: 'sell', route: '/master/brands', roles: backOffice },
      { label: 'nav.products', icon: 'shopping_basket', route: '/master/products', roles: backOffice },
      { label: 'nav.packs', icon: 'inventory', route: '/master/packs', roles: backOffice },
      { label: 'nav.packTypes', icon: 'widgets', route: '/master/pack-types', roles: backOffice },
      { label: 'nav.packUnits', icon: 'straighten', route: '/master/pack-units', roles: backOffice },
    ],
  },
  {
    label: 'nav.surveys', icon: 'quiz', roles: backOffice, children: [
      { label: 'nav.questions', icon: 'help', route: '/surveys/questions', roles: backOffice },
      { label: 'nav.choiceLists', icon: 'checklist', route: '/surveys/choice-lists', roles: backOffice },
      { label: 'nav.reportConfig', icon: 'tune', route: '/planning/report-config', roles: backOffice },
    ],
  },
  {
    label: 'nav.reports', icon: 'assessment', roles: backOffice, children: [
      { label: 'nav.operationalReports', icon: 'summarize', route: '/reports', roles: backOffice },
      { label: 'nav.reportViewer', icon: 'insert_chart', route: '/reports/viewer', roles: backOffice },
      { label: 'nav.chartManufacturerYesNo', icon: 'bar_chart', route: '/reports/charts/manufacturer-yes-no', roles: backOffice },
    ],
  },
  {
    label: 'nav.clientPortal', icon: 'travel_explore', roles: adminOnly, children: [
      { label: 'nav.clientDashboard', icon: 'insights', route: '/client', roles: adminOnly },
      { label: 'nav.executionOverview', icon: 'fact_check', route: '/client/executions', roles: adminOnly },
    ],
  },
  {
    label: 'nav.people', icon: 'groups', roles: adminOnly, children: [
      { label: 'nav.employees', icon: 'badge', route: '/users/employees', roles: adminOnly },
      { label: 'nav.customers', icon: 'apartment', route: '/master/customers', roles: adminOnly },
      { label: 'nav.customerUsers', icon: 'person', route: '/users/customer-users', roles: adminOnly },
    ],
  },
];
