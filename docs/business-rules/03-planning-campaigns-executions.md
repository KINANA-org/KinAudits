# 03 - Planning, Campaigns, Executions, Visits, Report Config, Import, Jobs

Business-rules catalogue extracted from the legacy Retail Audit system (ASP.NET Web Forms 4.5 + SQL Server stored procedures + SSRS).
Target: .NET 10 / EF Core / Angular, SSRS retained.

Source roots used in citations:

- `APP/` = `backend/RetailAuditorSystem/` (legacy web app)
- `SP:<name>` = `Audit/database/legacy-schema/dbo/StoredProcedures/<name>.sql`
- `TBL:<name>` / `VW:<name>` = `Audit/database/legacy-schema/dbo/Tables|Views/<name>.sql`
- Typed DataSets: `APP/App_Code/RetailDataSet.xsd` and `ReportsDataSet.xsd` (TableAdapter methods map to the SP of the same name, unless stated otherwise)

Conventions: "MUST" = enforced by legacy code (client JS, server C#, or SQL). "(client-only)" = enforced only in browser JS, so a crafted request bypasses it. Where the legacy behaviour is a defect it is still listed as a rule (what the system *does*), with a pointer to Section 6.

---

## 1. Lifecycle overview

```
 [Customer]
     |
     v
 DEAL (deals)  ---- Admin/Deal/AddDeal, Deals, UpdateDeal
     |  1..n
     v
 CAMPAIGN (campaigns)  ---- Admin/Campaign/AddCampaign.aspx (3-tab wizard)
     |  Tab 1: name AR/EN + SCOPE
     |         campaignsDistricts   (where: districts)
     |         campaignsManufacturers / campaignsBrands / campaignsProducts (what)
     |  Tab 2: REPORT SETS (reportSets) per survey: Manufacturers(1) / Brands(3) / Products(4)
     |         -> campaigns{Manufacturers|Brands|Products}Questions (the questions the
     |            mobile surveyor must answer per entity; caps 8 cooler / 3 brand / 7 product)
     |         -> campaign.isConfigured = 1 ; campaignsExportFormats (PDF/DOCX/XLSX)
     |  Tab 3: PERIODS (periods, non-overlapping date ranges) + export formats -> Finish
     v
 SCHEDULE (schedules = one row per month/year, get-or-create)
     |
     v
 VISIT PLANNING (Admin/Visit/Visits.aspx)
     visits (employee x schedule x outlet x visitFreqNo)
     + visitDetails (statusId=1 "new", coords 0,0)
     + campaignsVisits (visit <-> campaign, via campaignsDistricts of outlet's district;
                        district auto-added to campaign scope if missing)
     |
     v
 MOBILE EXECUTION OF VISIT (out of scope of this file; writes visitDetails
     start/end time, GPS, statusId=3 "completed", answers)
     |
     v
 VISIT REVIEW (Admin/Visit/VisitReview.aspx) - filter, preview, map, delete (no approval step)
     |
     v
 EXECUTION definition (executions) - Admin/Execution/AddExecution
     interval: 1 = period range | 2 = schedule (month) range | 3 = free date range
     status 21 pending
     |
     v
 EXECUTION RUN (Admin/Execution/PreviewExecution.aspx -> "Execute", manual, synchronous)
     status 22 in-progress
     fan-out: exportFormat x reportSet x {city/region, city, all}
              (only cities/regions having COMPLETED visits (statusId=3) in the window)
     -> executionReportsInstances + executionReportsParameters
     -> SSRS ReportExecution2005 render "/RetailAuditReports/<templateKey>"
     -> files under REPORT_OutputPath\ReportOutput\<campaignId>\<execNameEN_id>\...
     -> zip -> status 23 done   (any exception -> status 24 error + log file)
     |
     v
 DOWNLOAD zip (Executions.aspx / PreviewExecution.aspx)
```

No scheduled/automatic job exists anywhere (see PLN-J01..J03). Every execution is triggered by a user click.

---

## 2. Rules

### 2.1 Deals

| ID | Rule (precise, testable) | Legacy source | Data touched |
|---|---|---|---|
| PLN-001 | Deal Arabic name is required, must contain Arabic characters only (ValidateArabicField) and must start with an Arabic letter (ValidateArabicFieldStart). (client-only) | APP/Admin/Deal/AddDeal.aspx `userValid()`; UpdateDeal.aspx same | deals.dealName |
| PLN-002 | Deal English name is required, English characters only, must start with an English letter. (client-only) | AddDeal.aspx / UpdateDeal.aspx JS | deals.dealNameEN |
| PLN-003 | Customer is required for a deal. (client-only) | AddDeal.aspx JS | deals.customerId |
| PLN-004 | New deal is created with isActive = true; empty notes/remarks are stored as NULL. | AddDeal.aspx.cs:24 `btn_add_Click` | deals |
| PLN-005 | On insert, Arabic deal name must be unique **within the same customer** -> SQL error 50000; English name unique within same customer -> 60000. UI shows the corresponding duplicate message. | SP:BE_Deal_Insert; AddDeal.aspx.cs:24 | deals |
| PLN-006 | On update, Arabic/English name uniqueness is checked **globally across all customers** excluding the deal itself (50000 / 60000). Inconsistent with PLN-005 - see D-01. | SP:BE_Deal_Update; UpdateDeal.aspx.cs:62 | deals |
| PLN-007 | Deals list filter "status": -1 = all (BE_Deal_SearchAll), 1 = active, 0 = inactive (BE_Deal_Search). Free text searches dealName, dealNameEN and customerName (LIKE). Ordered by dealId DESC. | Deals.aspx.cs:92 `ReteriveDealsData`; SP:BE_Deal_Search, BE_Deal_SearchAll | deals, customers |
| PLN-008 | Inactive deals are shown grayed in the grid. The single toggle button deactivates an active deal (confirm "freeze") or activates an inactive one via BE_Deal_ActivateDeactivate. | Deals.aspx.cs:56,75 | deals.isActive |
| PLN-009 | Deleting a deal is a hard delete; any SQL error (FK) shows a generic error message. | Deals.aspx.cs:29; SP:BE_Deal_Delete | deals |
| PLN-010 | Deal edit page lists the deal's campaigns (all campaigns filtered in C# by dealId) and allows: activate/deactivate campaign, delete campaign (hard delete; cascades to executions, scope tables, periods via FK cascade), edit (-> AddCampaign.aspx?campaignId=) and add (-> AddCampaign.aspx?DealId=). | UpdateDeal.aspx.cs:56,100,125,156; SP:BE_Campaign_Delete, BE_Campaign_ActivateDeactivate | campaigns (+cascades) |
| PLN-011 | Deal flags accessVisitLog (default 0), monitorProgress (default 0), autoReporting (default 1), isPublished (default 1) exist in schema but no planning screen reads or writes them. | TBL:deals | deals |

### 2.2 Campaign definition (wizard tab 1)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-020 | A campaign always belongs to exactly one deal. New campaign takes dealId from query string `DealId`; edit loads by `campaignId`. | AddCampaign.aspx.cs:17 `Page_Load` | campaigns.dealId |
| PLN-021 | Campaign Arabic name: required, Arabic-only, starts with Arabic letter; English name: required, English-only, starts with English letter. (client-only) | AddCampaign.aspx:177 `validCampaign()` | campaigns.campaignName/NameEN |
| PLN-022 | Campaign Arabic name must be unique **globally** (all deals) -> 50000; English name unique globally -> 60000. Update excludes self. | SP:BE_Campaign_Insert, BE_Campaign_Update | campaigns |
| PLN-023 | New campaign is inserted with reportScopeId = 1, isPublished = false, publishNotes = "", isConfigured = false, isActive = true. Update writes reportScopeId = 1, isPublished = false, publishNotes = "", isActive = true (re-activates an inactive campaign on every save). | AddCampaign.aspx.cs:796 `SaveCampaignData` | campaigns |
| PLN-024 | At least one manufacturer MUST be selected to save tab 1 (server). Brands and products are optional (their validation is commented out). | AddCampaign.aspx.cs:796 | campaignsManufacturers |
| PLN-025 | Geographic scope is chosen through City -> Region -> District grids. Only district selections are persisted (campaignsDistricts); city/region check boxes are UI helpers that check/uncheck their districts. "Select all" on a district grid toggles every district row. | AddCampaign.aspx.cs:131,187,239,3241 | campaignsDistricts |
| PLN-026 | Product scope is hierarchical: manufacturers are added from a modal (all manufacturers), brands are listed per selected manufacturer, products per selected brand; "check all" exists for brands and for products. | AddCampaign.aspx.cs:319,538,572,676,703,3024,3038 | campaignsManufacturers/Brands/Products |
| PLN-027 | In edit mode, unchecking a brand queues the brand and all its products for removal; removing a manufacturer row queues the manufacturer, all its brands and all its products for removal. | AddCampaign.aspx.cs:572, 3627-3700 | *ToBeRemove ViewStates |
| PLN-028 | If any removals are queued and the user has not yet confirmed, saving shows a confirmation popup with the counts to be removed; "Yes" sets the confirmation flag and the user must save again; "No" reloads the page discarding all unsaved changes. | AddCampaign.aspx.cs:796, 3807, 3813 | - |
| PLN-029 | Save order: insert/update campaign; insert all products; delete removed products; insert brands; delete removed brands; insert manufacturers; delete removed manufacturers; insert districts; delete removed districts. Not transactional. | AddCampaign.aspx.cs:796-1060 | campaign scope tables |
| PLN-030 | Scope inserts are idempotent: duplicate (campaign, X) rows are silently ignored (UNIQUE constraint + empty CATCH). | SP:BE_Campaigns{Manufacturers,Brands,Products,Districts}_Insert | scope tables |
| PLN-031 | Inserting a campaign product also inserts the product's brand into campaignsBrands (ignored if already present). | SP:BE_CampaignsProducts_Insert | campaignsBrands |
| PLN-032 | Removing a manufacturer/brand/product from scope: first tries a plain delete; if it fails (FK from *Questions), deletes all campaign*Questions rows of that entity in this campaign and then deletes the scope row. Removing a district: delete, errors ignored (district stays if referenced by campaignsVisits). | SP:BE_Campaigns{Manufacturers,Brands,Products}_Delete, BE_CampaignsDistricts_Delete | scope + *Questions |
| PLN-033 | Tab 1 "Next" saves and moves to tab 2; "Save" saves and stays. | AddCampaign.aspx.cs:767,788 | - |

### 2.3 Report sets (wizard tab 2)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-040 | A report set = one report (from the survey's report list) + filters + the scope entities it applies to, inside one campaign. Three kinds by surveyId: 1 = Manufacturers, 3 = Brands, 4 = Products. | AddCampaign.aspx.cs:1286, 1771, 2090 | reportSets |
| PLN-041 | Report-set Arabic/English names: required, Arabic-only/English-only, starting with a letter of that script; report is required. (client-only) | AddCampaign.aspx:213,253,292 | reportSets |
| PLN-042 | Report-set names are unique **within the campaign**: Arabic -> 50000, English -> 60000 (update excludes self). | SP:BE_reportSets_Insert / _Update | reportSets |
| PLN-043 | English report-set name is sanitized before saving: "+" -> "Plus"; each of `# % * $ @` -> "_" (used in file/folder names). | AddCampaign.aspx.cs SaveManufacturerReportSet/SaveBrandReportSet/SaveProductReportSet | reportSets.reportSetNameEN |
| PLN-044 | Report drop-down lists all reports linked to the survey (surveysReports.surveyId = 1/3/4), regardless of report isActive, ordered by reportId DESC. | APP/App_Code/WebService.cs BindManufacturersReports/BindBrandsReports/BindProductsReports; SP:BE_Reports_SelectAll | reports |
| PLN-045 | "Answer" and "Calculation method" lists are populated only if the selected report's type hasAnswerChoices = true. Answer options = choices of the choice list of the report's question with the highest questionId; calculation methods = all calculationMethods. | WebService.cs BindReportAnswer/BindCalculationMethods; SP:BE_Choices_SelectbyReportId | reportSets.answer, calculationMethodId |
| PLN-046 | Chain filter options: -99 = all (stored as NULL), -88 = "exclusive" (outlets with any chain), -77 = "none" (outlets without chain), or a specific chainId. Outlet type "" = all (NULL). | AddCampaign.aspx.cs BindReportSet_*_DropDownLists; TBL:reportSets (chain FK NOCHECK) | reportSets.chainId, outletTypeId |
| PLN-047 | Presentation form default = second item (index 1). Presentation form + report type + survey determine the SSRS template (PLN-147). | AddCampaign.aspx.cs:1108 | reportSets.presentationFormId |
| PLN-048 | Manufacturer report set: at least one manufacturer MUST be checked; groupedBy = headerGroupedBy = 1 (manufacturer). | AddCampaign.aspx.cs:1286 | reportSets |
| PLN-049 | Brand report set: at least one brand MUST be selected; groupedBy options 1 = manufacturer / 3 = brand (default 3); headerGroupedBy 1 / 3. industryId and segmentId are derived from the selected brands: single distinct value -> that id, more than one -> -99 -> stored NULL ("multiple"). | AddCampaign.aspx.cs:1771; AddCampaign.aspx:1377-1391; SP:BE_ReportParameterValue_GetIndustryByBrand, _GetSegmentByBrand | reportSets |
| PLN-050 | Product report set: at least one product MUST be selected; groupedBy options 1/3/4 (default 4 product); headerGroupedBy 1/3/4 (default 3). industry, category, classification, segment and packUse are derived from the selected products: single distinct value -> id, otherwise NULL (displayed "متعدد"/multiple, packUse "الكل"/all). Product picker can be filtered by category and pack use. | AddCampaign.aspx.cs:2090, 3256-3290; AddCampaign.aspx:1785-1801; SP:BE_ReportParameterValue_Get{Industry,Category,Classification,Segment,PackUseId}; SP:BE_reportSets_SelectAll | reportSets |
| PLN-051 | Report set insert stores surveyReportId = surveysReports row matching (surveyId, reportId); if no such row exists nothing is inserted. | SP:BE_reportSets_Insert | reportSets |
| PLN-052 | For each selected entity x each question of the report (BE_Questions_SelectByReportId, ordered by questionOrder) a campaign*Questions row is created linking the campaign entity, the report set and the entity-question (surveyQuestionId). | AddCampaign.aspx.cs:1395-1440, 1890-1915, ~2220-2245 | campaigns{Manufacturers,Brands,Products}Questions |
| PLN-053 | Side effect: when linking a question to an entity, the master link manufacturersQuestions / brandsQuestions / productsQuestions(entity, question) is created if missing, or re-activated (isActive = 1) if it exists. This makes the question appear in the mobile survey of that entity. | SP:BE_Campaigns{Manufacturers,Brands,Products}Questions_Insert | *Questions master tables |
| PLN-054 | Cooler rule (manufacturer report sets): if a report question is a cooler question in survey 1 (surveysQuestions.isCoolerQuestion = 1), the manufacturer may not exceed MOBILE_MAX_COOLERS (8) distinct cooler questions in this campaign; when allowed, question **68** (cooler availability) is also linked. Non-cooler manufacturer questions are not capped. | AddCampaign.aspx.cs:1416-1436; SP:BE_CampaignsCoolerQuestions_ValidateCount; Web.config:168 | campaignsManufacturersQuestions |
| PLN-055 | Brand cap: a campaign brand may not exceed MOBILE_MAX_BRANDS (3) distinct questions. Product cap: a campaign product may not exceed MOBILE_MAX_PRODUCTS (7) distinct questions. | AddCampaign.aspx.cs:1904, 2228; SP:BE_Campaigns{Brands,Products}Questions_ValidateCount; Web.config:169-170 | campaign*Questions |
| PLN-056 | Cap check: count = distinct questions already linked to the entity in this campaign **excluding the question being added**; the link is refused only if count > MAX (so MAX+1 questions can end up linked, see D-09). Refused entities are listed in an alert; the report set itself is still saved with the remaining links. | same as PLN-054/055; AddCampaign.aspx:69 `ShowCountError` | - |
| PLN-057 | Editing a report set deletes all its campaign*Questions rows for this campaign and recreates them from the current selection. | SP:BE_CampaignsManufacturersQuestions_Delete, BE_CampaignsBrandsQuestions_Delete, BE_CampaignsProuctsQuestions_Delete | campaign*Questions |
| PLN-058 | Deleting a report set is a hard delete (campaign*Questions cascade); errors show a generic message. | AddCampaign.aspx.cs:2824, 3407, 3562; SP:BE_reportSets_Delete | reportSets |
| PLN-059 | "Copy" on a report-set row pre-fills the form (entities and filters) from an existing report set in "new" mode (no edited id), allowing a near-duplicate to be saved under a new name. | AddCampaign.aspx.cs:3818, 3868, 3899 | - |
| PLN-060 | Report-set grids show only active report sets of the campaign (isActive = 1), newest first. | SP:BE_reportSets_SelectAll | reportSets |
| PLN-061 | Tab 2 "Next" requires at least one report set in any of the three grids; otherwise an error div is shown. On success: campaign.isConfigured = 1, campaignsExportFormats deleted and re-inserted from the checked formats with isPublished = false. | AddCampaign.aspx.cs:2542-2576; SP:BE_Campaign_isConfigured, BE_campaignsExportFormats_Delete/_Insert | campaigns.isConfigured, campaignsExportFormats |

### 2.4 Periods and export formats (wizard tab 3)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-070 | Period Arabic/English names required with script rules; start and end dates required (dd/MM/yyyy); start <= end (ValidateDateStartEnd). (client-only) | AddCampaign.aspx:329 `validPeriod()` | periods |
| PLN-071 | Period toDate is computed as end date + 1 day - 1 second; however SP parameters are DATE, so stored toDate is the end date itself (time lost). Inserted with isPublished = true, publishNotes NULL, isActive = true. | AddCampaign.aspx.cs:2654, 3757; SP:BE_periods_Insert (@toDate date) | periods |
| PLN-072 | Periods of the same campaign must not overlap: error 70000 if new fromDate OR new toDate falls BETWEEN an existing period's fromDate and toDate (inclusive). A new period that fully encloses an existing one is NOT detected (D-07). Update excludes itself. UI alert "cannot add this period because periods conflict". | SP:BE_periods_Insert, BE_periods_Update; AddCampaign.aspx:383 | periods |
| PLN-073 | Deleting a period first deletes every execution whose fromPeriodId or toPeriodId is that period (and, by FK cascade, their report instances), then the period. No confirmation of this cascade. | SP:BE_periods_Delete | executions, periods |
| PLN-074 | Period grid shows count of report instances generated by executions that reference the period. | SP:BE_periods_SelectAll | - |
| PLN-075 | At least one export format must be checked to finish (client-only). Format id 3 is hidden from the campaign export list; the first format is always checked and disabled (mandatory). | AddCampaign.aspx:392 `validateCeckboxList`; AddCampaign.aspx.cs:2595 `BindExportFormats` | campaignsExportFormats |
| PLN-076 | Finish: isConfigured = 1, export formats rewritten (delete + insert, isPublished = false), redirect to Deals list. | AddCampaign.aspx.cs:2702 | campaigns, campaignsExportFormats |
| PLN-077 | Only campaigns with isConfigured = 1 are offered on the Executions search screen. | APP/Admin/Execution/Executions.aspx.cs:147 | - |

### 2.5 Schedules (months)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-080 | A schedule is a month (monthNo 1-12, FK monthes) + year; (monthNo, year) is UNIQUE. | TBL:schedules | schedules |
| PLN-081 | Add schedule: month input "MM/yyyy" required; JS rejects past months (string comparison, buggy across years - D-10). Inserted active with remarks. | APP/Admin/Schedule/AddSchedule.aspx(.cs):14 | schedules |
| PLN-082 | Schedule insert is get-or-create: if the unique constraint fails, the existing **active** schedule id for that month/year is returned (NULL if the existing one is inactive). | SP:BE_Schedule_Insert | schedules |
| PLN-083 | Schedule list: search by year (4 digits, regex) and status 1/0 (no "all"); ordered by year, month. | Schedules.aspx.cs:49 | schedules |
| PLN-084 | Schedule activate/deactivate toggle; delete is hard delete (fails on FK, error message). Update has no server validation. | Schedules.aspx.cs:76,94; UpdateSchedule.aspx.cs:36 | schedules |
| PLN-085 | Schedule display name = `<monthNameEN>-<year>` (and Arabic variant). | SP:BE_Schedule_SelectAll | - |

### 2.6 Visit planning (assignment)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-090 | Planning screen defaults the month to the current month (MM/yyyy). Surveyor list = active employees with role id 2. | APP/Admin/Visit/Visits.aspx.cs:24; SP:BE_Employee_SearchByRole(2, true) | employees |
| PLN-091 | "Search" loads the schedule for the chosen month/year and shows the surveyor's visits grouped by district (accordion), each visit with its linked campaigns. Only active visits are shown. | Visits.aspx.cs:217; SP:BE_Schedule_Search, BE_District_SearchVisit, BE_Visit_Search, BE_CampaignsVisits_SelectbyVisitId | visits |
| PLN-092 | Outlet search requires city, region and district (client-only) plus optional outlet type/chain/name; only active outlets are listed, grouped by district. | Visits.aspx.cs:572; Visits.aspx `ValidateSearchPanel`; SP:BE_District_SearchOutlet, BE_Outlet_SearchVisit | outlets |
| PLN-093 | Each outlet is marked "assigned" if any visit (any employee) exists for it in the selected schedule, else "not assigned"; counter "assigned x / y" per district. | Visits.aspx.cs:127; SP:BE_Outlet_SearchVisit | - |
| PLN-094 | Assign outlets: month required and not in the past (year < current, or same year and month < current) and a campaign required (deal -> campaign cascade). (client-only) | Visits.aspx JS; Visits.aspx.cs:306 `greenRow_Click` | - |
| PLN-095 | Assign: schedule is get-or-created (PLN-082); for every selected outlet a new visit is inserted (employee, schedule, outlet, assignedDate = now, isActive = 1). There is no duplicate prevention: visitFreqNo = number of existing visits for (employee, schedule, outlet) + 1, so re-assigning creates an additional visit frequency. | Visits.aspx.cs:306; SP:BE_Visit_Insert | visits |
| PLN-096 | Each new visit gets a visitDetails row with statusId = 1, all times NULL, start lat/long = 0. deadlineDate is never set. | Visits.aspx.cs:306; TBL:visitDetails, visits | visitDetails |
| PLN-097 | Each new visit is linked to the selected campaign (campaignsVisits). If the outlet's district is not yet in the campaign's scope, the district is automatically added to campaignsDistricts. campaignVisitFreqNo = existing links of (campaign, visit) + 1; PK (campaignId, visitId) makes a second link fail (error swallowed). | SP:BE_CampaignsVisits_Insert; Visits.aspx.cs:306 | campaignsVisits, campaignsDistricts |
| PLN-098 | Remove visits (confirm "delete from all campaigns"): visits whose visitDetails.statusId = 3 (completed) are skipped with alert "cannot remove completed visits"; others are deleted via BE_Visit_Delete. | Visits.aspx.cs:373 `redRow_Click` | visits |
| PLN-099 | BE_Visit_Delete: hard delete; if it fails (FK), soft delete (isActive = 0). Then remaining active visits of the same (employee, schedule, outlet) with higher visitFreqNo are decremented by 1 (renumbering). | SP:BE_Visit_Delete | visits |
| PLN-100 | Reassign: selected visits move to another surveyor (popup lists all role-2 employees except current); only employeeId changes (visitFreqNo not recalculated). | Visits.aspx.cs:445,489; SP:BE_Visit_Assign | visits.employeeId |
| PLN-101 | Copy: selected visits are copied to another month (MM/yyyy) for the same surveyor and outlet: schedule get-or-create, new visit + visitDetails(status 1). The copy is NOT linked to any campaign and the target month is not checked against the past. | Visits.aspx.cs:476,489 | visits, visitDetails |
| PLN-102 | Add/remove campaign for selected visits: campaign required; inserts/deletes campaignsVisits rows; errors per visit are swallowed. | Visits.aspx.cs:621,701; SP:BE_CampaignsVisits_Insert/_Delete | campaignsVisits |
| PLN-103 | A visit can belong to several campaigns (campaignsVisits); one physical visit feeds all of them. | TBL:campaignsVisits | - |

### 2.7 Visit review

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-110 | Review filters: status (visit status type 1), employee (or all), city/region/district cascade, outlet type, chain, deal -> campaign, outlet name (LIKE on Arabic or English name), date from/to (dd/MM/yyyy, from <= to client-only). -1 = no filter. | APP/Admin/Visit/VisitReview.aspx.cs:94; SP:BE_Visit_Review | - |
| PLN-111 | Date filter applies to the visit's actual end date (CAST(visitDetails.endTime AS date)), not the planned month; visits with NULL endTime are excluded whenever a date bound is given. | SP:BE_Visit_Review | - |
| PLN-112 | Only active visits that are linked to at least one campaign (inner join campaignsVisits -> campaigns -> deals) appear; DISTINCT rows; page size 20. | SP:BE_Visit_Review; VisitReview.aspx.cs:84 | - |
| PLN-113 | Delete from review uses the same BE_Visit_Delete but does NOT block completed visits (inconsistent with PLN-098, D-12). | VisitReview.aspx.cs:213 | visits |
| PLN-114 | Preview shows visit details; the Google map with start/end markers is shown only when statusId = 3. | VisitReview.aspx.cs:247; SP:BE_Visit_GetVisitDetails | - |
| PLN-115 | There is no approve/reject workflow for visits in the back office. | (absence) | - |

### 2.8 Execution definition

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-120 | Execution requires deal -> campaign and an interval type: 1 = predefined campaign periods, 2 = schedules (months), 3 = free date range. | APP/Admin/Execution/AddExecution.aspx.cs:53,78 | executions |
| PLN-121 | Type 1: start and end period required; server rejects if end.fromDate < start.toDate or end.fromDate < start.fromDate (so start == end is allowed only through the "same period" branch; consecutive periods allowed). | AddExecution.aspx.cs:78 | fromPeriodId/toPeriodId |
| PLN-122 | Type 2: start and end schedule required; server rejects if (startYear*12+startMonth) > (endYear*12+endMonth). | AddExecution.aspx.cs:78 | fromScheduleId/toScheduleId |
| PLN-123 | Type 3: from/to dates required (dd/MM/yyyy), from <= to. | AddExecution.aspx JS | fromDate/toDate |
| PLN-124 | Execution name is generated, not typed: type 1 same period "فترة X" / "X Period ", else "من فترة A الي فترة B" / "From A Period To B Period"; type 2 "شهر X" / "Month X" (X = monthNameEN-year) or "From Month A To Month B"; type 3 "من تاريخ d1 الي تاريخ d2" / "From Date d1 To Date d2" (dd/MM/yyyy); every "/" replaced with "-". | AddExecution.aspx.cs:78 | executionName/NameEN |
| PLN-125 | Insert values: executionStartTime = now, statusId = 21 (pending), isAutomatic = false, isPublished = true, isActive = true. There is no uniqueness check in SQL; any exception shows "duplicate execution". | AddExecution.aspx.cs:78; SP:BE_Execution_Insert | executions |
| PLN-126 | Update execution: same validation; keeps current statusId; resets executionStartTime = now; names are read-only. | UpdateExecution.aspx.cs:102 | executions |
| PLN-127 | Executions list filters: month (MM/yyyy -> 1st of month, matches executionStartTime OR executionEndTime month/year), deal (required, client), campaign (required, client; configured campaigns only), status (status type 2). Ordered by executionEndTime DESC. | Executions.aspx.cs:61; SP:BE_Execution_Search | - |
| PLN-128 | Grid actions: Edit hidden when status is 22 or 23; Preview/Execute hidden when 22; Download visible only when 23; "last run" column = executionEndTime (ar-EG). | Executions.aspx.cs:76 | - |
| PLN-129 | Remove execution: deletes report instances and the execution, then deletes the output folder and the .Zip file on disk. | Executions.aspx.cs:169; SP:BE_Execution_Delete | executions, executionReportsInstances, files |
| PLN-130 | Execution statuses (statusTypeId 2): 21 pending, 22 in progress, 23 done, 24 error. Table default is 22 but app inserts 21. | TBL:executions; SP:BE_Status_ExecutionStatus | statuses |
| PLN-131 | Any status update sets executionEndTime = now; status 22 also sets executionStartTime = now. | SP:BE_Execution_UpdateStatus | executions |

### 2.9 Execution run - report instance generation

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-140 | Execute is refused with "already in progress" if status = 22; otherwise status is set to 22 first. | PreviewExecution.aspx.cs:195 | executions.statusId |
| PLN-141 | Output folder `{REPORT_OutputPath}ReportOutput\{campaignId}\{executionNameEN}_{executionId}` is deleted and recreated on every run; all previous report instances of the execution are deleted. | PreviewExecution.aspx.cs:195 | files, executionReportsInstances |
| PLN-142 | Reporting window: type 1 = start period fromDate .. end period toDate 23:59:59; type 2 = 1st day of start month 00:00 .. last day of end month 23:59:59; type 3 = fromDate 00:00 .. toDate 23:59:59. | VW:v_ExecutionDetails; SP:BE_Execution_SelectDetailsById | - |
| PLN-143 | Geography fan-out only covers cities (and regions) that have at least one **completed** visit (visitDetails.statusId = 3) linked to the campaign with endTime inside the window. | SP:BE_CampaignsDistricts_SelectCities_CompleteVisits, _SelectRegionsByCityId_CompleteVisits | - |
| PLN-144 | Instances generated = for each campaign export format x each active report set x each qualifying city: one instance per qualifying region of that city, one city-level instance (region NULL), and one "all" instance (city NULL). (The "all" instance is created inside the city loop - see D-20.) District-level instances are never generated (districtId always NULL). | PreviewExecution.aspx.cs:195-330 | executionReportsInstances |
| PLN-145 | Instance English name = `{cityNameEN|All}_{regionNameEN|All}_All_` + (`{segment}_{classification}_` when surveyId != 1) + `{reportId}`. | PreviewExecution.aspx.cs:195-330 | reportInstanceNameEN |
| PLN-146 | Instance insert errors (e.g. UNIQUE(reportSet, execution, format, city, region, district)) are swallowed. | PreviewExecution.aspx.cs; TBL:executionReportsInstances | - |
| PLN-147 | SSRS template for an instance = reportTemplates row with same reportTypeId as the report and same surveyId as the report set, that is linked to the report set's presentationFormId in reportTemplatesPresentations. | SP:BE_ReportTemplate_SelectByReportInstance | reportTemplates |
| PLN-148 | Parameters stored per instance = the template's parameters (parametersTemplates); value mapping by parameterId: 4 city, 5 region, 6 district, 7 outletType, 8 chain, 10 outlet, 14 manufacturerIds, 15 questionIds, 17 fromSchedule, 20 toSchedule, 21 presentationForm, 22 category, 23 productIds, 24 industry, 25 segment, 26 brandIds, 27/28 from/to period, 30 campaign, 31 classification, 33 packType (-99), 34 pack (-99), 35 cityNameEN, 36 regionNameEN, 37 questionTextEN, 38 product names, 39 sizeUnitNameEN, 42 " - "+packUseNameEN, 45 brand/manufacturer names, 47/48 from/to label, 51 packUseId, 54 calculationMethod, 55 "segment - classification - category", 56 packTypeNameEN, 57 manufacturer names, 58 answer (trimmed) or -99, 59 groupedBy, 61 outletTypeNameEN, 62 chainName, 63 fromDate or "9/9/1900", 64 toDate + 1 day - 1 s, 65 districtNameEN. Any NULL -> "-99". | PreviewExecution.aspx.cs:420 `SetParameters`; SP:BE_Parameters_SelectByTemplate, BE_ExecutionReportsParameters_Insert | executionReportsParameters |
| PLN-149 | Entity id lists: surveyId 4 -> productIds from the report set's product questions, brandIds/manufacturerIds derived from those products; surveyId 3 -> brandIds + their manufacturers, names = brand names; surveyId 1 -> manufacturerIds, brand = -99. Lists are "id," concatenations (DISTINCT) with trailing comma trimmed. | SP:BE_CommaSeparated_ReportInstance{Products,ProductsBrands,ProductsManufacturers,Brands,Manufacturers}, BE_CommaSeparated_GetAllBrandManufactureNames | - |
| PLN-150 | Question ids parameter = ALL questions of the report (reportsQuestions), not only those linked to the campaign entities. | SP:BE_CommaSeparated_ReportInstanceQuestionIds | - |
| PLN-151 | Product-name header parameter (38): headerGroupedBy 1 -> manufacturer names of the products, 3 -> brand names of the products, else product names. | PreviewExecution.aspx.cs:420 | - |
| PLN-152 | From/To label parameters (47/48) by interval type: period name / schedule name (monthNameEN-year) / date dd/MM/yyyy. | PreviewExecution.aspx.cs:420 | - |
| PLN-153 | Sentinels understood by RPT_* SPs: -99 = no filter; chain -88 = any chain, -77 = no chain; date "9/9/1900" = no date (SPs compare '09/09/1900'). | PreviewExecution.aspx.cs:420; SP:RPT_Manufacturer_Percent_Detail and siblings | - |

### 2.10 Rendering and output

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-160 | Each instance is rendered through SSRS ReportExecution2005 at path `/RetailAuditReports/{reportTemplateKey}` with the stored parameters and the instance's export format; timeout infinite; credentials from appSettings. | PreviewExecution.aspx.cs `ExecuteReport` | - |
| PLN-161 | Export formats: 1 PDF (.pdf), 2 WORDOPENXML (.docx), 3 WORDOPENXML (.docx) (labelled PowerPoint .pptx in ReportService.aspx), 4 EXCELOPENXML (file extension ".xls" - D-22); default .docx. | PreviewExecution.aspx.cs; ReportService.aspx.cs | exportFormats |
| PLN-162 | File path: `{execFolder}\{reportSetNameEN}_{reportSetId}\{instanceNameEN}_{instanceId}.{ext}` (ext already begins with "." -> double dot). The relative path is saved on the instance. | PreviewExecution.aspx.cs; SP:BE_ExecutionReportInstances_InsertPath | executionReportsInstances.reportInstancePath |
| PLN-163 | Render errors per instance are swallowed (only a JS console log); the run continues. | PreviewExecution.aspx.cs | - |
| PLN-164 | After all instances: execution folder is zipped to `{execFolder}.Zip` (old zip deleted), status -> 23, success message. | PreviewExecution.aspx.cs:952 `ZipFile` | executions, files |
| PLN-165 | Any unhandled exception: writes `log_{ticks}.txt` (stack trace + message) in the execution folder and sets status 24. | PreviewExecution.aspx.cs:964,984 | executions, files |
| PLN-166 | Download streams the zip with Content-Type "Application/pdf" and attachment filename = zip name. | PreviewExecution.aspx.cs:1004; Executions.aspx.cs:169 | - |

### 2.11 Report definitions (Admin/Reports)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-170 | Reports list filters: survey, name (matches Arabic or English), status -1/1/0, report type. | APP/Admin/Reports/Reports.aspx.cs:125; SP:BE_Reports_Search | reports |
| PLN-171 | Only report types 7 (percentage) and 8 (sum) can be deleted from the grid. Edit routes: 7 -> UpdatePercentageReport, 8 -> UpdateSumReport, other -> UpdateReport (name/EN/active/remarks only; survey and type disabled). | Reports.aspx.cs:49,102,150 | reports |
| PLN-172 | Sum report: exactly one survey; candidate questions = survey questions with answerFormatId != 1; at least 2 questions MUST be checked; inserted as type 8, isAppRecord = false, isDefault = false, active; reportsQuestions(order 0, required) per question; surveysReports(survey, report, isCoolerReport = false). | AddSumReport.aspx.cs:29 | reports, reportsQuestions, surveysReports |
| PLN-173 | Percentage report: numerator and denominator questions required (answerFormatId != 1) and MUST differ; type 7; numerator questionOrder = 0, denominator = 1. | AddPercentageReport.aspx.cs:41 | reports, reportsQuestions |
| PLN-174 | Updating sum/percentage report always sets isActive = true and deletes then re-inserts its reportsQuestions. Percentage edit assumes row 0 = numerator, row 1 = denominator. | UpdateSumReport.aspx.cs:58; UpdatePercentageReport.aspx.cs:47 | reports, reportsQuestions |
| PLN-175 | Report names follow the Arabic/English naming rules (PLN-001/002). | Add*/Update* report pages JS | - |

### 2.12 Report calculations (SSRS data SPs)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-180 | All report data counts only completed visits (visitDetails.statusId = 3). | SP:RPT_Manufacturer_Percent_Detail, RPT_Manufacturer_Sum_Detail, other RPT_* | - |
| PLN-181 | Percentage: @questionId = "numeratorId,denominatorId"; per visit and manufacturer returns questionAnswer1 = answer of numerator question and questionAnswer2 = SUM of denominator answers for the same manufacturer and visit; the ratio is computed in the RDL (not in source). | SP:RPT_Manufacturer_Percent_Detail | - |
| PLN-182 | Sum: SUM(CONVERT(int, answer)) per visit / manufacturer / question, for question types 3 or 4 (numeric). | SP:RPT_Manufacturer_Sum_Detail | - |
| PLN-183 | Common filters: campaign, entity id list (rpt_FnSplit), outlet, chain (-99/-88/-77), outlet type, district, region, city; schedule range via scheduleId >= from and <= to (assumes ids ordered chronologically); period filter = visits whose endTime falls in a period of the range; date filter on endTime. | SP:RPT_* | - |

### 2.13 Excel outlet import

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-190 | Template columns (Sheet1, A..M): Chain, Outlet Name, Outlet Name English, Outlet Address, Outlet Type, Outlet Tel No, Outlet Fax, Contact Person, Contact Tel No, Contact Email, District, Grade, remarks. First row is header. | APP/Excel/Template.xlsx; outletimport.aspx.cs:24 | - |
| PLN-191 | Required per row: Outlet Name, Outlet Type, District; missing -> row error. | outletimport.aspx.cs:24 | - |
| PLN-192 | Chain, outlet type and district are resolved by exact name (first match); unknown name -> row error. Blank chain -> chainId "-1". | outletimport.aspx.cs; SP:RPT_Chains_GetByChainName, RPT_OutletTypes_GetByTypeName, RPT_Districts_GetByDistrictName | - |
| PLN-193 | Duplicate rule: an outlet with the same name in the same district is rejected ("Outlet is already existing."). Rows are inserted one by one, so a duplicate later in the same file is also rejected. | SP:RPT_Outlets_Check_ByOutletNameDistrictId, RPT_Outlet_Insert_Batch | outlets |
| PLN-194 | Imported outlets: isActive = 1, creatorUserId = current user, creationDate = now; no GPS coordinates. | outletimport.aspx.cs | outlets |
| PLN-195 | Rejected rows are exported to `Outlets_Issues_ddMMyyyyHHmmss.xlsx` (original columns + ErrorReason) with a download link; otherwise a success message. No transaction - valid rows stay inserted. | outletimport.aspx.cs | files |

### 2.14 Jobs / automation

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| PLN-J01 | There are no background or scheduled jobs. Quartz 2.5.0 is referenced (packages.config:56, bin) but no IJob, no quartz config, no scheduler start in Global.asax. | APP/packages.config; APP/Global.asax | - |
| PLN-J02 | executions.isAutomatic and deals.autoReporting exist but are never acted upon (always false / ignored). Execution run is manual and synchronous in the HTTP request. | AddExecution.aspx.cs; TBL:deals | - |
| PLN-J03 | Visit deadline (visits.deadlineDate), eligibleFrom, and publish flags are never set or enforced by planning screens. | TBL:visits, visitDetails | - |

---

## 3. Algorithms

### 3.1 Visit generation (assignment) - `Visits.aspx.cs:306 greenRow_Click`

1. Validate (client): month chosen, not past; campaign chosen; outlets checked.
2. `scheduleId = BE_Schedule_Insert(month, year, true, null)` (get-or-create, PLN-082).
3. For each checked outlet:
   1. `visitId = BE_Visit_Insert(employeeId, scheduleId, outletId, now, true)`; visitFreqNo = count(existing same employee/schedule/outlet) + 1.
   2. `visitDetails.Insert(visitId, start=null, end=null, pic=null, lat/long 0, eligibleFrom=null, statusId=1, failureReason=null, remarks=null)`.
   3. `BE_CampaignsVisits_Insert(campaignId, visitId)`: ensure campaignsDistricts(campaign, outlet.districtId) exists (insert if not); insert campaignsVisits(campaign, campaignDistrictId, freq = count(campaign,visit)+1, visit). Exceptions swallowed.
4. Rebind visits and outlet grids.

Delete (`BE_Visit_Delete`): try DELETE; on error set isActive = 0; renumber active siblings (same employee/schedule/outlet) with visitFreqNo > deleted one by -1.

### 3.2 Execution run - `PreviewExecution.aspx.cs:195 Btn_Execute_Click`

1. Load execution; if status 22 -> error, stop. Else `BE_Execution_UpdateStatus(id, 22)`.
2. Recreate folder `{OutputPath}ReportOutput\{campaignId}\{execNameEN}_{id}`.
3. `BE_ExecutionReportInstances_Delete(id)`.
4. Window (start, end) from v_ExecutionDetails by intervalTypeId (PLN-142).
5. cities = completed-visit cities (PLN-143); formats = campaignsExportFormats; reportSets = BE_reportSets_SelectAll(campaign).
6. For format, reportSet, city: for region in completed-visit regions of city -> insert instance(city, region); insert instance(city, NULL); insert instance(NULL, NULL). (errors swallowed)
7. For each instance of execution: template = BE_ReportTemplate_SelectByReportInstance; SetParameters(template, instance) -> executionReportsParameters (PLN-148..152); render via SSRS in instance format; save file; InsertPath.
8. Zip folder; status 23. On exception: log file + status 24.

### 3.3 Report calculation

- Sum: per completed visit in window and filters, `SUM(int(answer))` for each (manufacturer|brand|product, question); RDL aggregates by groupedBy / headerGroupedBy (1 manufacturer, 3 brand, 4 product).
- Percentage: numerator answer vs SUM(denominator answers) per visit/entity; ratio in RDL.
- Answer-choice reports (hasAnswerChoices): reportSet.answer (e.g. a choice text) passed as parameter 58 and calculationMethodId as 54; the RDL/SP counts visits whose answer equals the chosen choice (calculation in RPT SPs/RDL, outside this area's code).

### 3.4 Excel import - `outletimport.aspx.cs:24`

1. Save uploaded file to `~/Excel/{clientFileName}`; open via ACE OLEDB (HDR=YES), first sheet.
2. For each row: check required fields; resolve chain/type/district ids by name; collect errors.
3. If valid and no existing outlet (name + district): insert; else add to failed list with reason.
4. If failed list non-empty: write issues workbook and show link; else success.

---

## 4. Screen inventory

| Page | Purpose | Key fields | Actions | SPs |
|---|---|---|---|---|
| Admin/Deal/Deals.aspx | List deals | status, search text | add, edit, toggle active, delete | BE_Deal_Search, BE_Deal_SearchAll, BE_Deal_ActivateDeactivate, BE_Deal_Delete |
| Admin/Deal/AddDeal.aspx | Create deal | name AR/EN, customer, notes, remarks | save, cancel | BE_Deal_Insert, customers list |
| Admin/Deal/UpdateDeal.aspx | Edit deal + its campaigns | same + campaign grid | update, campaign add/edit/toggle/delete | BE_Deal_Update, BE_Campaign_SelectAll, BE_Campaign_ActivateDeactivate, BE_Campaign_Delete |
| Admin/Campaign/AddCampaign.aspx | Campaign wizard (3 tabs) | names, districts, manufacturers/brands/products, report sets, periods, export formats | save, next/prev, report-set save/update/copy/delete, period save/update/delete, finish | BE_Campaign_*, BE_Campaigns*_Insert/Delete/Select*, BE_reportSets_*, BE_Campaigns*Questions_*, *_ValidateCount, BE_ReportParameterValue_*, BE_periods_*, BE_campaignsExportFormats_*, BE_ExportFormats_SelectAll |
| Admin/Campaign/Campaigns.aspx, UpdateCampaign.aspx | Empty stubs | - | - | - |
| Admin/Schedule/Schedules.aspx / AddSchedule / UpdateSchedule | Months | MM/yyyy, year, status, remarks | add, edit, toggle, delete | BE_Schedule_Insert/Search/Update/Delete/ActivateDeactivate |
| Admin/Visit/Visits.aspx (also Visits_old.aspx, PlanVisit.aspx iframe wrapper) | Plan visits per surveyor per month | month, employee, city/region/district/type/chain/name, deal/campaign | search, assign, remove, reassign, copy, add/remove campaign | BE_Schedule_*, BE_Visit_Insert/Delete/Assign/Search, BE_District_SearchVisit/SearchOutlet, BE_Outlet_SearchVisit, BE_CampaignsVisits_* , BE_Employee_SearchByRole |
| Admin/Visit/VisitReview.aspx | Review visits | status, employee, geography, type, chain, deal/campaign, outlet name, date range | search, preview (map), delete | BE_Visit_Review, BE_Visit_GetVisitDetails, BE_Visit_Delete |
| Admin/Execution/Executions.aspx | List/download executions | month, deal, campaign, status | add, edit, preview, download, remove | BE_Execution_Search, BE_Execution_Delete |
| Admin/Execution/AddExecution.aspx / UpdateExecution.aspx | Define execution | deal, campaign, interval type, periods/schedules/dates | save | BE_Execution_Insert/Update, BE_periods_SelectAll, BE_Schedule_SelectAll, BE_IntervalType_SelectAll |
| Admin/Execution/PreviewExecution.aspx | Show and run execution | read-only definition | execute, download | see 3.2 |
| Admin/Executioner.aspx | Old prototype runner (type 2 only) | - | execute | BE_City_SelectByCampaign etc. (do not port) |
| Admin/ReportService.aspx | SSRS test page (hard-coded instances) | - | render | (do not port) |
| Admin/Reports/Reports.aspx, AddSumReport, AddPercentageReport, UpdateSumReport, UpdatePercentageReport, UpdateReport | Report definitions | survey, name AR/EN, type, questions, active, remarks | add sum/percentage, edit, delete (7/8) | BE_Reports_*, BE_ReportsQuestion_*, BE_SurveyReports_Insert, BE_Questions_SelectAllbySurveyId, BE_Questions_SelectByReportId |
| Excel/outletimport.aspx | Bulk outlet import | file upload | import, download issues | RPT_Chains_GetByChainName, RPT_OutletTypes_GetByTypeName, RPT_Districts_GetByDistrictName, RPT_Outlets_Check_ByOutletNameDistrictId, RPT_Outlet_Insert_Batch |
| App_Code/WebService.asmx | Cascading drop-down data | - | - | BE_Deal_SelectAll, BE_Campaign_SelectbyDealId, BE_Reports_SelectAll, BE_Choices_SelectbyReportId, BE_CalculationMethods_SelectAll, city/region/district binds |

---

## 5. Stored procedures (this area)

| SP | Summary |
|---|---|
| BE_Deal_Insert / _Update | Insert/update deal; dup name 50000/60000 (per customer on insert, global on update). |
| BE_Deal_Search / _SearchAll / _ActivateDeactivate / _Delete | List with filters; toggle; hard delete. |
| BE_Campaign_Insert / _Update | Global unique AR/EN name (50000/60000); returns row. |
| BE_Campaign_Delete / _ActivateDeactivate / _isConfigured | Hard delete (FK cascades); toggle isActive; set isConfigured. |
| BE_Campaign_SelectAll / _SelectById / _SelectbyDealId | Lists ordered by id desc; by id joins deal names. |
| BE_Campaigns{Manufacturers,Brands,Products,Districts}_Insert | Idempotent insert; product insert also adds its brand. |
| BE_Campaigns{Manufacturers,Brands,Products}_Delete | Delete; on FK error delete the entity's campaign questions first. Districts: errors ignored. |
| BE_reportSets_Insert / _Update / _Delete / _SelectAll / _SelectById | Unique names per campaign; surveyReportId resolved from (survey, report); list active only with "multiple" labels. |
| BE_Campaigns{Manufacturers,Brands,Products}Questions_Insert | Ensure/activate master entity-question link, then link campaign entity + report set + surveyQuestion. |
| BE_CampaignsManufacturersQuestions_Delete, BE_CampaignsBrandsQuestions_Delete, BE_CampaignsProuctsQuestions_Delete | Remove all question links of a report set in a campaign. |
| BE_CampaignsCoolerQuestions_ValidateCount, BE_CampaignsBrandsQuestions_ValidateCount, BE_CampaignsProductsQuestions_ValidateCount | Distinct question count per campaign entity excluding the question being added. |
| BE_ReportParameterValue_Get{Industry,IndustryByBrand,Segment,SegmentByBrand,Classification,Category,PackUseId} | Single distinct attribute of selected entities, or -99 if multiple. |
| BE_periods_Insert / _Update | Overlap check (70000) by endpoints only. |
| BE_periods_Delete | Deletes executions referencing the period, then the period. |
| BE_periods_SelectAll / _SelectbyId | List with instance count. |
| BE_campaignsExportFormats_Insert / _Delete / _SelectAll; BE_ExportFormats_SelectAll / _SelectByExecution | Campaign formats; distinct formats used by an execution. |
| BE_Schedule_Insert | Get-or-create by unique (month, year). |
| BE_Schedule_Search / _SelectAll / _Update / _Delete / _ActivateDeactivate | Schedule maintenance; display name monthNameEN-year. |
| BE_Visit_Insert | Always inserts; visitFreqNo = existing count + 1. |
| BE_Visit_Delete | Hard delete or soft delete fallback; renumber visitFreqNo. |
| BE_Visit_Assign (AssignVisit duplicate unused) | Change employee of a visit. |
| BE_Visit_Search, BE_District_SearchVisit, BE_District_SearchOutlet, BE_Outlet_SearchVisit | Planning grids. |
| BE_CampaignsVisits_Insert / _Delete / _SelectbyVisitId | Link visit to campaign; auto-add district to campaign. |
| BE_Visit_Review, BE_Visit_GetVisitDetails | Review list / single visit detail. |
| BE_Execution_Insert / _Update / _Delete | Plain insert/update; delete removes instances first. |
| BE_Execution_Search / _SelectbyId / _SelectDetailsById | List with names; details via v_ExecutionDetails windows. |
| BE_Execution_UpdateStatus | Set status + end time (+ start time for 22). |
| BE_CampaignsDistricts_SelectCities_CompleteVisits / _SelectRegionsByCityId_CompleteVisits | Geography with completed visits in window. |
| BE_ExecutionReportInstances_Insert / _Delete / _SelectAll / _InsertPath | Instance CRUD and file path. |
| BE_ReportTemplate_SelectByReportInstance | Template by report type + survey + presentation form. |
| BE_Parameters_SelectByTemplate, BE_ExecutionReportsParameters_Insert / _SelectAll, BE_ReportInstanceParameters_SelectByReportInstanceId | Template parameters and stored values. |
| BE_CommaSeparated_* | Comma lists of entity ids/names for an instance. |
| BE_Reports_Search / _SelectAll / _SelectbyId / _Insert / _Update / _Delete, BE_ReportsQuestion_*, BE_SurveyReports_Insert | Report definitions. |
| BE_Choices_SelectbyReportId, BE_CalculationMethods_SelectAll | Answer choices / calc methods for report sets. |
| RPT_Manufacturer_Percent_Detail, RPT_Manufacturer_Sum_Detail (+ Brand/Product/Chart variants) | SSRS data: completed visits, filters, sentinels. |
| RPT_Chains_GetByChainName, RPT_OutletTypes_GetByTypeName, RPT_Districts_GetByDistrictName, RPT_Outlets_Check_ByOutletNameDistrictId, RPT_Outlet_Insert_Batch | Import lookups and insert. |

---

## 6. Defects and security issues (do not carry over; keep intent)

| ID | Issue | Source | Intent to keep |
|---|---|---|---|
| D-01 | Deal name uniqueness differs between insert (per customer) and update (global). | BE_Deal_Insert/Update | Decide one scope (recommend per customer). |
| D-02 | AddCampaign uses `static` fields for DealID and deleteConfirmation - shared across all users/sessions. | AddCampaign.aspx.cs | Per-request/per-user state. |
| D-03 | ID membership via `string.Contains` ("1" matches "12", "21") when removing/rechecking manufacturers, brands, products. | AddCampaign.aspx.cs:3157,3223,3654,3674,3697,3857 | Exact id equality. |
| D-04 | Scope save, report-set save and execution run are not transactional; many errors swallowed (empty CATCH / try-catch). | multiple | Use transactions; surface errors. |
| D-05 | Campaign update forces isActive = true and isPublished = false. | SaveCampaignData | Preserve existing flags. |
| D-06 | Period toDate loses end-of-day time (DATE param) while code intends 23:59:59. | BE_periods_Insert | Inclusive end date. |
| D-07 | Period overlap misses enclosing periods. | BE_periods_Insert/Update | Full interval overlap check. |
| D-08 | Period delete silently deletes executions. | BE_periods_Delete | Block or confirm. |
| D-09 | Report-set cap check is off by one (count excludes the new question, compared with ">"). | *_ValidateCount + C# | Enforce count <= MAX including new. |
| D-10 | Past-month checks done in JS only and with string comparison of "mm/yyyy". | AddSchedule.aspx, Visits.aspx | Server-side date validation. |
| D-11 | Visits can be duplicated freely (repeat assignment = new frequency); copy creates visits not linked to any campaign. | BE_Visit_Insert; Visits.aspx.cs:489 | Confirm whether multiple frequencies intended; copy should keep campaign links (open question). |
| D-12 | Completed visits can be deleted from VisitReview (blocked only in planning). | VisitReview.aspx.cs:213 | Block deleting completed visits everywhere. |
| D-13 | Schedule get-or-create returns NULL if existing schedule is inactive. | BE_Schedule_Insert | Handle inactive schedule explicitly. |
| D-14 | Execution insert error message always says "duplicate" though no uniqueness rule exists. | AddExecution.aspx.cs | Real validation messages. |
| D-15 | UpdateExecution loads fromPeriodId into the End list and toPeriodId into the Start list (swapped). | UpdateExecution.aspx.cs:48 | Correct binding. |
| D-16 | Execution run is synchronous in the web request, infinite SSRS timeout, no concurrency lock beyond status 22 check (race). | PreviewExecution.aspx.cs | Background job with lock. |
| D-17 | Status 22 set but a crash before catch (e.g. app pool recycle) leaves execution stuck "in progress" forever (Edit/Execute hidden). | PreviewExecution.aspx.cs, Executions.aspx.cs:76 | Timeout/recovery. |
| D-18 | Schedule range in RPT SPs compares scheduleId numerically (assumes ids chronological). | RPT_* | Compare (year, month). |
| D-19 | Date sentinel typo '09-09/1900' in some SPs. | RPT_* | Use NULL for "no filter". |
| D-20 | The "all" (city NULL) instance is inserted inside the per-city loop - relies on swallowed UNIQUE failure (NULLs in UNIQUE: SQL Server treats NULLs equal, so later inserts fail silently). | PreviewExecution.aspx.cs | Generate once per format x report set. |
| D-21 | File name has double dot; download Content-Type "Application/pdf" for zip. | PreviewExecution.aspx.cs | application/zip. |
| D-22 | EXCELOPENXML saved with ".xls" extension. | PreviewExecution.aspx.cs | .xlsx. |
| D-23 | SSRS credentials (domain admin user) and password stored in plaintext in Web.config (also commented production credentials and an `sa` connection string); Executioner.aspx and ReportService.aspx hard-code credentials. | Web.config:163-176; Admin/Executioner.aspx.cs; Admin/ReportService.aspx.cs | Use secret store / service account. |
| D-24 | Google Maps API key hard-coded in VisitReview markup. | VisitReview.aspx | Config/secret. |
| D-25 | ReportService.aspx builds SQL by string concatenation (getcityName) - SQL injection; test page reachable in prod. | Admin/ReportService.aspx.cs | Remove. |
| D-26 | Executioner.aspx hard-codes campaign 5 for regions and writes into web root. | Admin/Executioner.aspx.cs | Remove. |
| D-27 | Import saves upload under web root with client file name (path traversal, no type/size check, no HasFile check). | Excel/outletimport.aspx.cs | Validate and store safely. |
| D-28 | Import error path calls RPT_Chains_GetNameById, RPT_OutletTypes_GetNameById, RPT_Districts_GetNameById which do not exist in the schema -> crash when a duplicate is found. | Excel/outletimport.aspx.cs | Implement name echo correctly. |
| D-29 | Import creationDate formatted "MM/dd/yyyy hh:mm:ss" (12h without AM/PM); blank chain stored as -1 (no such chain). | outletimport.aspx.cs | Proper datetime; NULL chain. |
| D-30 | District/type/chain matched by name only - district names are ambiguous across regions. | RPT_Districts_GetByDistrictName | Match with region/city. |
| D-31 | Deal/schedule "Activate" command names are inverted relative to behaviour. | Deals.aspx.cs, Schedules.aspx.cs | Clear toggle semantics. |
| D-32 | UpdateReport loads surveyId from SP always 0; percentage update relies on row order. | UpdateReport.aspx.cs, UpdatePercentageReport.aspx.cs | Explicit numerator/denominator roles. |
| D-33 | Many rules client-only (names, required fields, date order, campaign required for assignment). | various JS | Enforce on server. |
| D-34 | BE_Reports_SelectAll ignores isActive - inactive reports can be chosen for report sets. | SP:BE_Reports_SelectAll | Filter active (confirm). |
| D-35 | Answer choices come from the question with MAX(questionId) of the report only. | SP:BE_Choices_SelectbyReportId | Explicit "answer question" of report. |

---

## 7. Open questions

1. Is creating several visits for the same surveyor/outlet/month (visitFreqNo > 1) a real business need (multiple frequencies) or an accident of BE_Visit_Insert?
2. Should "Copy visits" keep the campaign links of the source visits?
3. Should deleting a completed visit ever be allowed (VisitReview allows it)?
4. Deal name uniqueness: per customer or global? Campaign name uniqueness: global (as now) or per deal?
5. Mobile caps: intended maximum is MAX or MAX+1? JS alert text says manufacturers limit 7 (flag 1) but no code path raises flag 1 - is a non-cooler manufacturer question cap required?
6. Should district-level report instances be generated (districtId always NULL today; parameter 6/65 exist)?
7. Export format 3: DOCX or PowerPoint? It is hidden in the campaign screen; confirm whether it is retired.
8. What do statusId values other than 1 and 3 mean for visits (status type 1 seed data not in repo)? Is there a "failed" status with failureReasonCode used by reports?
9. Intended semantics of executions.isAutomatic, deals.autoReporting, deals.monitorProgress, accessVisitLog and all isPublished/publishNotes/headerNotes fields - should automatic scheduled executions be built (Quartz was referenced)?
10. Should report sets use only the questions actually linked to the campaign entities (parameter 15 today passes all report questions)?
11. Report template selection when multiple templates match (isDefault column unused): which wins?
12. Is visits.deadlineDate / visitDetails.eligibleFrom expected to be set at planning time?
13. Percentage/sum ratio and answer-choice calculations live in RDL files not present in the repo - confirm RDLs will be kept unchanged under SSRS.
