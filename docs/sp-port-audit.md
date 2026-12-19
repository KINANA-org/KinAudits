# Stored-procedure port audit (2026-12-13)

Every procedure that is in use and is not an SSRS/report-site procedure was checked against the new C# code: its SQL was read and the code that replaces it located (file:line). The per-procedure results, with evidence and notes, are in [sp-port-audit.tsv](sp-port-audit.tsv).

## Totals (594 procedures in use = 653 − 59 unused)

| Status | Count | % of 594 |
|---|---:|---:|
| Ported (same behaviour) | 250 | 42.1% |
| Ported with a deliberate change | 70 | 11.8% |
| Not needed in the new design (Identity, generic lookups, pages deliberately not ported, tables missing from the schema) | 79 | 13.3% |
| **Done** | **399** | **67.2%** |
| Left, reporting: execution run, customized reports, reporting site (77 found earlier + 11 the audit moved here) | 88 | 14.8% |
| Left, gaps in screens marked done | 13 | 2.2% |
| Unsure, needs a decision | 4 | 0.7% |
| **Left to convert** | **105** | **17.7%** |
| SSRS report procedures, staying in the database while SSRS stays | 90 | 15.2% |

The 11 moved to "left, reporting" belong to the client portal's ExecutionDetails tab (search and download of the generated report files) or to the execution run: BE_ExecutionReportInstances_Search / _getHeaderData, BE_Reports_SelectbyCampaignId / _SelectbyExecutionId, BE_Chain / OutletType / Outlet_SelectbyExecution, BE_Industry / Segment / PackUse_SelectByCampaignId, BE_CampaignsDistricts_SelectbyCampaignIdRegionId. `ClientPortalService` covers the dashboard and the execution cards/overview; the ExecutionDetails tab and zip download (RPT-051..062) have no code yet.

## Gaps in modules marked done (13)

| Procedure | Gap | Rule |
|---|---|---|
| BE_Outlet_Search, BE_Outlet_SearchAll | No creation-date from/to filter on the outlet list (the master-data engine only supports equality filters) | MD-170 |
| BE_Outlet_Insert, BE_Outlet_Update | Outlet image (`outletImagePath`) is never set, although the mobile app reads it | MD-164 |
| BE_OutletTypeSegment_Insert, _Delete, BE_OutletTypeSegments_Search | No screen or API maintains outlet-type segments; only the read used when a new outlet inherits them exists | MD-167/168 |
| BE_Pack_Search, BE_Pack_SearchAll | Default order is newest first instead of size unit, then pack type | MD-144 |
| BE_Product_SearchByBrandID | Pack use / type / unit / size filters missing; products with inactive packs not hidden | MD-121, MD-128 |
| BE_Schedule_Search | Admin schedules list: no year filter; sorted by id desc instead of year, month | PLN-083 |
| BE_periods_SelectAll | Period grid counts executions using the period; legacy showed the number of report instances | PLN-074 |
| BE_reportSets_SelectAll | Report-set list omits segment, classification, category and pack use (with "multiple"/"all" labels) | PLN-060 |

## Unsure (4)

| Procedure | Question |
|---|---|
| BE_Employee_SelectAllSupervisors | No code looks up supervisors; 02 §7 open question 11 asks whether supervisors are needed |
| BE_Survey_SelectbyReportId | No known caller; the closest code (report detail) does not hide survey 2 as the procedure does |
| BE_PresentationForms_SelectAll | The wizard offers only active forms flagged as report forms; the procedure returned all forms |
| BE_Status_SelectAll | Visit review status filter is hard-coded to 1 and 3; legacy listed every status (only 1 and 3 are ever written) |

## Undocumented differences found in passing

- Dropdown lookups return active rows only unless `all=true` is passed; the legacy procedures returned inactive rows too.
- The add-question choice-list dropdown lists active lists, oldest first (legacy: all, newest first). An inactive list in use by a question does not appear when the question is edited.
- The surveyor list matches the role by name ("Surveyors"), not role id 2.
- Employee search also matches the user name (customer-user search does too, and says so in a comment).
- Renaming a brand or category regenerates only that entity's product names.

## By category

| Category | Ported | Changed | Not needed | Left (reporting) | Gap | Unsure |
|---|---:|---:|---:|---:|---:|---:|
| CRUD | 123 | 22 | 55 | 0 | 1 | 3 |
| LOOKUP | 87 | 15 | 17 | 10 | 9 | 1 |
| LOGIC | 40 | 29 | 7 | 1 | 3 | 0 |
| REPORT (CWS dashboard pivots) | 0 | 4 | 0 | 0 | 0 | 0 |

Add the 167 counted before the audit (90 SSRS, 22 execution run, 55 customized reports / reporting site) for the full picture.
