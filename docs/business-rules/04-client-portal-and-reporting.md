# 04 — Client Portal, Reporting Site and SSRS: Business Rules Catalogue

> Scope: the legacy client portal (`ClientSite/`), the legacy internal Arabic reporting site (`RetailAuditorReportingSite/`) and the SSRS project (`RetailReports/`, 66 `.rdl` files, 18 `.rsd` files, 1 `.rds` file).
> Status: extracted read-only from legacy code. Accuracy beats completeness of prose. Every rule cites its source.
> Passwords and secrets are written as `<redacted>`.

**Source path abbreviations**

| Prefix | Path |
|---|---|
| `CS/` | `C:/Users/LENOVO/AppData/Local/Temp/claude/s/197333585144/scratchpad/backend/RetailAuditorSystem/ClientSite/`. This is a working copy of the legacy backend's `ClientSite` folder; `BE/` is its parent `RetailAuditorSystem/`. |
| `RS/` | `D:/Projects/Github/KINANA/Retail Audit/Retail Audit Code Backup/Retail Audit Code Backup/Reporting Site/RetailAuditorReportingSite/` |
| `RR/` | `D:/Projects/Github/KINANA/Retail Audit/Retail Audit Code Backup/Retail Audit Code Backup/Reporting Site/RetailReports/` |
| `SP:` | Stored procedure `D:/Projects/Github/KINANA/Audit/database/legacy-schema/dbo/StoredProcedures/<name>.sql` |
| `VW:` / `FN:` | A view or function under the same `legacy-schema/dbo` folder |

---

## 1. Overview

### 1.1 The three components

| Component | Users | Language | Tech | Purpose |
|---|---|---|---|---|
| **Client portal** (`CS/`) | ASP.NET Identity roles `Client` (customer users) and `Admins` (employees) | English UI. Arabic data values are used internally, e.g. the answer `نعم`. | Web Forms. Uses a Client.master page, AjaxControlToolkit cascading dropdowns, ReportViewer 14 in remote mode, DataTables.js and PDF.js. | **Overview dashboard:** server-side pivot grids for availability, coolers and top-shop KPIs.<br>**Ready-Made reports:** browse completed scheduled executions, preview and download the PDF/DOCX/XLSX files generated per execution.<br>**Customized reports:** ad-hoc SSRS reports for Producers, Brands and Products, plus the Visits Log and Surveyors Follow-Up. |
| **Reporting site** (`RS/`) | Intended for internal employees. In practice it has no effective authentication (RPT-120). | Arabic UI | Web Forms + ReportViewer, plus SOAP `ReportExecution2005` batch rendering | Older Arabic versions of the customized reports. Also Excel-driven batch rendering of Word reports, and an Excel import of outlets. |
| **SSRS project** (`RR/`) | Called by both sites | Mostly English labels; some old reports have Arabic headers | SSRS 2008R2+ RDL; shared data source `RetailAuditDb`; every dataset is a stored procedure | 66 RDLs: Manufacturer, Brand and Product survey reports (Chart and Detail pairs), Visit Log with sub-reports, Follow-up, and legacy copies. |

### 1.2 Data scoping model (client to data)

```
AspNetUsers.Id ─(customerUsers.userSecId)→ customerUsers.customerUserId / customerId
customers.customerId ← deals.customerId ← campaigns.dealId ← executions.campaignId
campaigns ← campaignsDistricts / campaignsManufacturers / campaignsBrands / campaignsProducts / campaignsVisits
```

The only server-side customer scoping in the customized reports is on the **deal** dropdown. Campaigns, reports, executions and every SSRS call trust the IDs the browser sends (see section 6).

### 1.3 Shared sentinels and conventions

| Sentinel | Meaning | Where |
|---|---|---|
| `-99` | "All" for every id filter. In SPs this is `@x=-99 OR col=@x`; for list parameters it is `@x='-99' OR col IN rpt_FnSplit(@x)`. | Everywhere |
| `-111` | "All" location **collapsed into one row** named `ALL`. Used for the dashboard city only. | `CWS_Products_Avilabilty_Pivot` and the other CWS pivots |
| `-88` | Chain = "Exclusive", meaning the outlet belongs to *any* chain: `outlets.chainId IS NOT NULL` | Chain dropdowns and SPs |
| `-77` | Chain = "Not Included", meaning the outlet has no chain: `outlets.chainId IS NULL` | Chain dropdowns and SPs |
| `'09/09/1900'` | "No date bound". Sent by the UI when a date mode is unused. | Every report SP |
| `0` / `""` / `"الكل"` | "All" or "not selected" in the reporting site's DataLayer dropdowns, and in parts of the client Products page | `RS/DataLayer.cs`, `CS/CustomizedReports/Products*.cs` |
| `-1 / -2 / -3 / -4 / -6 / -7 / -9` | Synthetic "question" ids in the reporting site (RPT-131) | `RS/DataService.cs` |
| `groupedBy` / `headerGroupedBy` | 1 = Manufacturer (Producer), 3 = Brand, 4 = Product | Client pages, RDLs, `RPT_LKP_*_GetByIds` |
| `surveyId` | 1 = manufacturers survey, 3 = brands survey, 4 = products survey. 2 is not used by the reports. | `BE_Reports_SelectbyCampaignId`, `RPT_LKP_ReportTemplate` |
| `calculationMethodId` | 1 = Percentage, 2 = Count/Number | Client pages, RDLs |
| `presentationFormId` | 1 = Pie/Line chart, 2 = Bar chart, 21 = Detailed report (table) | Client pages, `reportTemplatesPresentations` |
| `visitDetails.statusId = 3` | Completed visit | Most SPs (several omit it; see section 6) |
| `executions.statusId = 23` | Completed execution. Only these appear in Ready-Made. | `CS/ReadyMade.aspx.cs` |

---

## 2. Business rules

### 2.1 Authentication, roles and customer scoping

| ID | Rule (precise, testable) | Legacy source | Data touched |
|---|---|---|---|
| RPT-001 | `/ClientSite/*` is accessible only to authenticated users in role `Admins` or `Client`. Everyone else is denied (`<allow roles="Admins"/><allow roles="Client"/><deny users="*"/>`). | `CS/Web.config` | AspNetUserRoles |
| RPT-002 | Login, employee user: if the employee record has `isActive = false`, show "Inactive user" and do not sign in. | `BE/Account/Login.aspx.cs` | employees |
| RPT-003 | Login, customer user: load `BE_CustomerUser_SelectbyUserId(user.Id).Rows[0]`. If `isActive = false`, show "User is Inactive". Otherwise sign in with a **persistent** cookie (`isPersistent = true`) and redirect to `ReturnUrl`, or to `~/ClientSite/dashboard.aspx` if there is none. | `BE/Account/Login.aspx.cs`, SP:BE_CustomerUser_SelectbyUserId | customerUsers, customers, AspNetUsers |
| RPT-004 | A customer user is resolved through `customerUsers.userSecId = AspNetUsers.Id`. The result supplies `customerUserId`, `customerId`, `customerName` (= `customers.customerNameEN`) and `isActive`. | SP:BE_CustomerUser_SelectbyUserId | customerUsers, customers |
| RPT-005 | The portal header shows `"{customerName} \| {userName}"` for role `Client`. | `CS/Client.master.cs` | customerUsers |
| RPT-006 | Anti-XSRF: on first request the master page sets an `__AntiXsrfToken` cookie and copies it into ViewState. Every postback validates the token and the user name; a mismatch throws "Validation of Anti-XSRF token failed". | `CS/Client.master.cs` | — |
| RPT-007 | Logout calls `SignOut()` and `Session.Abandon()`. | `CS/Client.master.cs` | — |
| RPT-008 | Admin mode: a user in role `Admins` sees **all** customers' data. On the dashboard `campaignIds = "-99"` and city/category lookups are called with `userId = null`. In Ready-Made the deals come from `BE_Deal_SelectAll` and the executions from `BE_Execution_SelectAll`. | `CS/dashboard.aspx.cs`, `CS/ReadyMade.aspx.cs` | deals, executions |
| RPT-009 | Client mode, dashboard: the campaign list is `BE_Campaign_SelectbyuserId(customerUserId)`. Its scope is campaigns → deals → customers → customerUsers, `WHERE customerUserId = @userId`, `ORDER BY campaignId DESC`. | `CS/dashboard.aspx.cs`, SP:BE_Campaign_SelectbyuserId | campaigns, deals, customerUsers |
| RPT-010 | Client mode, Ready-Made: deals come from `BE_Deal_SelectByUserId(customerUserId)` and executions from `BE_Execution_SelectbyUserId(customerUserId)`. Both filter on `customerUsers.customerUserId = @userId`. **Defect:** the parameter is declared `varchar` / `nvarchar` with no length (length 1), so only the first digit is compared. See D-02. | SP:BE_Deal_SelectByUserId, SP:BE_Execution_SelectbyUserId | deals, executions |
| RPT-011 | Client mode, customized reports: the deal dropdown is `BE_Deal_SelectByCustomerId(customerId)`, i.e. `deals.customerId = @customerId ORDER BY dealId DESC`. Admins get all deals. This is the **only** customer filter in the customized-report cascade. | `CS/DataService.cs` `BinddealbyCustomers` | deals |
| RPT-012 | Dashboard city lookup: distinct cities reachable via campaignsDistricts → districts → regions → cities, for campaigns of the user's customer. Both `@CampaignId` and `@userId` are optional (NULL = no filter). | SP:BE_city_SelectByCampaignUser | cities, campaignsDistricts |
| RPT-013 | Dashboard category lookup: distinct categories, including classification, industry and segment, of the products in `campaignsProducts` for campaigns of the user's customer. Same NULL-optional predicate as RPT-012. | SP:BE_Category_SelectByCampaignUser | categories, campaignsProducts |
| RPT-014 | Menu items "Visits Log" and "Surveyors Follow Up" carry CSS class `.Admin` and are hidden by JavaScript for non-admins. The server does **not** enforce this: a Client can open the URL directly (D-07). | `CS/Client.master`, JS | — |

### 2.2 Overview dashboard (`CS/dashboard.aspx`)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-020 | The client campaign-id list is built by string concatenation: it starts with `"0"` and appends `campaignId + ","` for each campaign. Campaigns 12 and 13 give `"012,13,"`, and no campaigns give `"0"`. The first campaign id is therefore prefixed with `0`, which is harmless after int conversion, and the list keeps a trailing comma. See D-03. | `CS/dashboard.aspx.cs` `GetCampaignIds` | campaigns |
| RPT-021 | Default date range: DateFrom = 1 January of the current year; DateTo = the last day of the current month. Display format is `dd/MM/yyyy`. When querying, DateTo becomes `DateTo + 1 day - 1 second` (inclusive end of day). | `CS/dashboard.aspx.cs` | — |
| RPT-022 | City dropdown: the cities from RPT-012, plus `"All "` = **-111** inserted at index 0 and `"Cities"` = **-99** at index 1. `-99` is selected by default. | `CS/dashboard.aspx.cs` | cities |
| RPT-023 | Location semantics in the CWS pivots: `@cityId = -111` returns one row labelled `ALL` (every location aggregated); `-99` returns one row per **city**; a specific city returns one row per **region** inside that city. | SP:CWS_Products_Avilabilty_Pivot, CWS_Manufacturer_* | cities, regions |
| RPT-024 | Serve-type dropdown: All = -99, Single Serve = 1, Multiple Serve = 2. The value is passed as `packUse`; `-99` = all. | `CS/dashboard.aspx` | packs.packUseId |
| RPT-025 | Coolers door dropdown: built from `BE_Choices_SelectbyChoiceListId(3)` (ordered by `choiceOrder`). The display text is `"1 Door"` when the choice text is `"1"`, otherwise `"{n} Doors"`. The **value** is `choiceTextEn`, which is later compared against `manufacturersSurveys.answerEN`. | `CS/dashboard.aspx.cs`, SP:BE_Choices_SelectbyChoiceListId | choices (list 3) |
| RPT-026 | Report-type dropdown, as value → label: 89 Product Availability (default), -200 Number of Coolers, 23 Top Shop, 26 Floor Displays, 33 Gandola, 35 Promotional Offers, 36 Advertising Materials, 39 Promotional Stands. The values are `reports.reportId`, except -200, which is synthetic. | `CS/dashboard.aspx` | reports |
| RPT-027 | Template selection: 89 uses the Availability grid; -200 uses the Coolers grid; every other report uses the "TopShop" grid, which adds a Calculation dropdown: Percentage = 1, Numbers = 2. | `CS/dashboard.aspx.cs` | — |
| RPT-028 | Question ids for a report are `BE_Questions_SelectByReportId(reportId)`, joined as `"id,id,"`. The TopShop grid uses only the first id (trailing comma removed). | `CS/dashboard.aspx.cs` `GetQuestionId` | reportsQuestions |
| RPT-029 | TopShop SP choice: if the first question's `questionTypeId = 3` (numeric), call `CWS_Manufacturer_NumVal_Pivot`; otherwise call `CWS_Manufacturer_YesNo_Pivot`. | `CS/dashboard.aspx.cs` | questions |
| RPT-030 | Availability pivot output columns: `Locations`, `Number of Outlets`, then one column per product. The product header is `packSize #$ packType #$ manufacturer #$ brand`; the `#$` separator is rendered as line breaks. Missing cells show `NA`. | `CS/dashboard.aspx.cs`, SP:CWS_Products_Avilabilty_Pivot | products |
| RPT-031 | **Availability %** per location and product = `CAST(ROUND(TotalShelfs / OutletCount, 2) * 100 AS varchar) + ' % '`, where:<br>`TotalShelfs` = COUNT DISTINCT outlets with `productsSurveys.answerEN = 'Yes'` for that product and any of the report's question ids, within the location, date window and campaigns;<br>`OutletCount` = COUNT DISTINCT outlets with a visit where `visitDetails.statusId = 3`, within the same location, date window and campaigns.<br>Only locations with `OutletCount > 0` are returned. Rows are ordered by LocationId, then pack size, then packTypeId. | SP:CWS_Products_Avilabilty_Pivot | productsSurveys, visits, visitDetails |
| RPT-032 | CWS pivot common filters:<br>• main query `visitDetails.statusId = 3`<br>• `@categoryId = -99` OR `products.categoryId = @categoryId`<br>• `@packUse = -99` OR `packs.packUseId = @packUse`<br>• `@campaignIds = '-99'` OR `campaignId IN rpt_FnSplit(@campaignIds)`<br>• `(@from = '09/09/1900' OR endTime >= @from) AND (@to = '09/09/1900' OR endTime <= @to)` | SP:CWS_* pivots | visitDetails |
| RPT-033 | Product label in the pivots: English names with Arabic fallback, `ISNULL(NULLIF(xNameEN,''), xName)`, for pack size, pack type, manufacturer and brand. | SP:CWS_Products_Avilabilty_Pivot | products, packs, brands |
| RPT-034 | **Coolers pivot:** the question id is hardcoded to **53**. `TotalValues` = COUNT DISTINCT outlets whose `manufacturersSurveys.answerEN = @doors` and `isCoolerAnswer = 1`, per location and manufacturer. Location rows are ordered by id descending. | SP:CWS_Manufacturer_Coolers_Pivot | manufacturersSurveys |
| RPT-035 | **YesNo pivot (TopShop):** `TotalYes` = COUNT DISTINCT outlets with `answerEN = 'Yes'` for the manufacturer. Calc 1 gives `ROUND(TotalYes / OutletCount, 2) * 100 + ' %'`; calc 2 gives `TotalYes`. | SP:CWS_Manufacturer_YesNo_Pivot | manufacturersSurveys |
| RPT-036 | **NumVal pivot (TopShop):** `TotalNumericAnswers` = `SUM(CAST(answerEN AS int))` per manufacturer. `TotalNumericQuestions` = the same sum over all manufacturers in the location. Calc 1 gives the share % (`0%` if the denominator is 0); calc 2 gives the raw sum. NULL is shown as `NA`. Only locations with `OutletCount > 0` are returned. | SP:CWS_Manufacturer_NumVal_Pivot | manufacturersSurveys |
| RPT-037 | On first page load the Availability grid runs automatically with the defaults, and no "no data" alert is shown. On later searches an empty result shows the SweetAlert "No data Available". | `CS/dashboard.aspx.cs`, JS | — |
| RPT-038 | Export uses DataTables `excelHtml5` (and `pdfHtml5`, which is defined but hidden in the UI). The file title is `"{city}\n{report}\n{category} - {serve}\n{dateFrom} - {dateTo}"`. Only Excel is offered. | `CS/dashboard.aspx` JS | — |
| RPT-039 | The footer-totals callback is commented out: there are **no** totals or averages row. | `CS/dashboard.aspx` JS | — |

### 2.3 Ready-Made reports (`CS/ReadyMade.aspx`, `ExecutionOverview.aspx`, `ExecutionDetails.aspx`)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-040 | The deal dropdown has `"All"` plus the deals from RPT-008 (admin) or RPT-010 (client). | `CS/ReadyMade.aspx.cs` | deals |
| RPT-041 | Execution cards are listed only when `statusId == 23` (completed) AND (the selected deal is All OR `dealId` matches). | `CS/ReadyMade.aspx.cs` | executions |
| RPT-042 | Card title is `campaignNameEN`. The subtitle is `executionNameEN` with the words "Month", "Date" and "From" removed and "To" replaced by "-". | `CS/ReadyMade.aspx.cs` | executions |
| RPT-043 | Card "reports count" = `reportInstances / exportFormatCount`, using integer division. This throws if `exportFormatCount = 0` (D-18). | `CS/ReadyMade.aspx.cs` | executionReportInstances |
| RPT-044 | Card "generation time" = `executionEndTime`, formatted `dd/MM/yyyy hh:mm:ss tt`. | `CS/ReadyMade.aspx.cs` | executions |
| RPT-045 | Card mode label by `intervalTypeId`: 1 = "Period", 2 = "Months" (schedules), 3 = "Date". | `CS/ReadyMade.aspx.cs` | executions |
| RPT-046 | Execution date window, from `v_ExecutionDetails`:<br>• interval 1: `period.fromDate` .. `period.toDate 23:59:59`<br>• interval 2: from-schedule month day 1 .. `EOMONTH(to-schedule) 23:59:59`<br>• interval 3: `fromDate 00:00:00` .. `toDate 23:59:59` | VW:v_ExecutionDetails | executions, periods, schedules |
| RPT-047 | Card counters:<br>• **Cities / Regions / Districts** = distinct `campaignsDistricts` geography having campaignsVisits whose `visitDetails.statusId = 3` and `endTime` is within the window.<br>• **Outlets** = distinct outlets under the same rule. | SP:BE_Counters_ExecutionLocations, BE_Counters_ExecutionOutlets | campaignsVisits, visitDetails |
| RPT-048 | Clicking a card navigates to `ExecutionOverview.aspx?executionId={id}`. The page does **not** check that the execution belongs to the user's customer (D-01). | `CS/ReadyMade.aspx.cs`, `CS/ExecutionOverview.aspx.cs` | executions |
| RPT-049 | ExecutionOverview reuses the dashboard pivots (RPT-022 .. RPT-039), scoped to the execution's single campaign. Cities come from `BE_City_SelectByCampaign` → `BE_CampaignsDistricts_SelectCities`; categories come from `BE_Category_SelectByCampaignId`. | `CS/ExecutionOverview.aspx.cs` | campaignsDistricts |
| RPT-050 | ExecutionOverview default dates:<br>• interval 1: `BE_StartEnd_GetByExecutionId_Periods` (fromDate / toDate)<br>• interval 2: `BE_StartEnd_GetByExecutionId_Schedules`, whose `"M-YYYY"` strings become the 1st of the from-month and the last day of the to-month<br>• interval 3: the execution's fromDate / toDate | `CS/ExecutionOverview.aspx.cs` | executions |
| RPT-051 | ExecutionOverview tabs: Overview (0) stays on the page. Producers (1), Brands (3) and Products (4) redirect to `ExecutionDetails.aspx?executionId=..&op=1/2/3`, which correspond to surveyId 1, 3 and 4. | `CS/ExecutionOverview.aspx.cs` | — |
| RPT-052 | "Download all" serves `REPORT_OutputPath + "ReportOutput//{campaignId}//{ExecutionName}_{executionId}.zip"`. If the file is missing, the error is swallowed. The response ContentType is wrongly `Application/pdf`. | `CS/ExecutionOverview.aspx.cs` | file system |
| RPT-053 | ExecutionDetails chain filter: `"All"` (null), `"Execlusive"` = -88, `"Not Included"` = -77, then the chains of outlets with completed visits in the execution window (`BE_Chain_SelectbyExecution`). | `CS/ExecutionDetails.aspx.cs` | chains |
| RPT-054 | ExecutionDetails outlet types: `BE_OutletType_SelectbyExecution(executionId, start, end)` returns distinct outletTypes of outlets with `statusId = 3` visits in the campaign within `[start, end]`. | SP:BE_OutletType_SelectbyExecution | outletTypes |
| RPT-055 | ExecutionDetails geography cascades (WebService.asmx):<br>• cities: `BE_CampaignsDistricts_SelectCities_CompleteVisits`<br>• regions: `BE_CampaignsDistricts_SelectRegionsByCityId_CompleteVisits`, i.e. regions having completed campaign visits within `[start, end]`, with no -99 handling<br>• districts: `BindDistrictbyCampaign`, whose cascade category is wrongly `"Region"` (D-15) | `CS/WebService.asmx.cs` | campaignsDistricts |
| RPT-056 | ExecutionDetails industry, segment, category and serve-type lookups are by campaign. `BE_Industry_SelectByCampaignId` resolves industries only through campaignsProducts → products → brands → segments. | `CS/WebService.asmx.cs`, SP:BE_Industry_SelectByCampaignId | industries |
| RPT-057 | The reports list is `BE_Reports_SelectbyExecutionId(surveyId, executionId)`: reports whose surveyReport is in the `reportSets` of the execution's campaign. | `CS/ExecutionDetails.aspx.cs` | reportSets, surveysReports |
| RPT-058 | Search is `BE_ExecutionReportInstances_Search(executionId, city, region, district, chain, outletType, reportId, surveyId, category, industry, segment, packUse, start, end)`. It returns only instances with `exportFormatId = 1` (PDF) whose visits are completed and within the window. **Defect:** district is always passed as NULL (D-15). | `CS/ExecutionDetails.aspx.cs`, SP:BE_ExecutionReportInstances_Search | executionReportInstances |
| RPT-059 | Report instance parameters are matched by hardcoded `parameterId`: 24 = industry, 25 = segment, 22 = category, 51 = packUse. | SP:BE_ExecutionReportInstances_Search, BE_ReportRunningParameters | executionReportsParameters |
| RPT-060 | Instance header data uses hardcoded parameterIds: 37 = ReportName (row exists only if present), 55 = Segment, 38 = ProductName, 42 = ServeType, 45 = BrandName, 47 = FromSchedule, 48 = ToSchedule, 57 = manufacturerName, 61 = OutletTypeName, 62 = chainName. The period is shown as `"From {from} to {to}"`, or a single value when from equals to. | SP:BE_ExecutionReportInstances_getHeaderData, `CS/ExecutionDetails.aspx.cs` | executionReportsParameters |
| RPT-061 | Preview opens `~/PDFJSViewer/web/viewer.html?file=/ReportOutput/{path}#page=1&zoom=65,40,500`. | `CS/ExecutionDetails.aspx.cs` | file system |
| RPT-062 | "Download selected" maps the extension from exportFormatId: 1 → `.pdf`, 2 → `.docx`, 3 → `.docx`, 4 → `.xlsx`, anything else → `.pdf`. It finds files matching `{FullName without id}*{ext}` in the folder, zips them into a `Reports` folder and names the archive `{ExecutionName}.zip`. | `CS/ExecutionDetails.aspx.cs` | file system |
| RPT-063 | Result grid rows alternate background colour `#eff0f1`. This is cosmetic. | `CS/ExecutionDetails.aspx.cs` | — |

### 2.4 Customized reports, client portal (English) — `CS/CustomizedReports/*`

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-070 | Common cascade: Deal (RPT-011) → Campaign (`RPT_Campaigns_SelectAll(dealId)`, i.e. `dealId = @dealId AND isActive = 1`) → Report → question / answer / calc method. The campaign and report ids are **not** re-validated against the customer on the server (D-05). | `CS/DataService.cs` | campaigns |
| RPT-071 | Report list = `BE_Reports_SelectbyCampaignId(surveyId, campaignId)`, with surveyId 1 for Producers, 3 for Brands and 4 for Products. It returns reports in `surveysReports` for that survey whose `surveyReportId` is in the campaign's `reportSets`, with `remarks` defaulting to `''`, ordered by reportId DESC. | SP:BE_Reports_SelectbyCampaignId | reports, reportSets |
| RPT-072 | Answer choices = `RPT_LK_ReportsChoices_SelectAll(reportId)`: distinct choices of the report questions' `choiceListId`, returned only when `reportTypes.hasAnswerChoices = 1`. The label is `choiceTextEN` and the **value is the Arabic `choiceText`**. | `CS/DataService.cs` `ReportQustionsChoicesEn`, SP | choices |
| RPT-073 | Calc-method dropdown: `RPT_LK_QuestionType_SelectByReportId(reportId)` returns `reports.reportTypeId` under the alias `questionId`. That value is passed to `RPT_LK_CalculationMethods_SelectAll(@questionTypeId)`, which returns methods only when the type is 1 or 2, and **no result set** otherwise. | SP:RPT_LK_QuestionType_SelectByReportId, RPT_LK_CalculationMethods_SelectAll | calculationMethods |
| RPT-074 | Question-id parameter = comma list of the report's question ids from `RPT_LK_ReportType_SelectByReportId(reportId)` (the reportsQuestions rows). The SP names are swapped relative to what they return. `questionName` = `reportNameEN`. | `CS/CustomizedReports/*.cs`, SP:RPT_LK_ReportType_SelectByReportId | reportsQuestions |
| RPT-075 | Date mode `rdoDateRanges`:<br>1 = Schedules (from/to scheduleId; names from `RPT_LK_Schedule_NameEN_ById.Expr1`)<br>2 = Predefined Periods (from/to periodId; name `periodNameEN`)<br>3 = Specific Dates (`dd/MM/yyyy`; end date + 1 day - 1 second)<br>Unused modes send `-99`, and unused dates send `"09/09/1900"`. | `CS/CustomizedReports/*.cs` | schedules, periods |
| RPT-076 | Schedules list = `RPT_LK_Schedule_SelectAll(campaignId)`: distinct schedules having campaign visits with `schedules.isActive = 1`. Label is `monthName + ' ' + year` (Expr1 Arabic, Expr2 English). | SP:RPT_LK_Schedule_SelectAll | schedules |
| RPT-077 | Periods list = `RPT_LKP_Periods_SelectByCampaignId(campaignId)`: `isActive = 1`. Unpublished periods are **not** excluded. The placeholder is `"Select Period"` = `""`. | SP:RPT_LKP_Periods_SelectByCampaignId | periods |
| RPT-078 | Geography lookups, each with `"All"` = -99:<br>• cities: `RPT_LK_Cities_SelectAll(campaign)`, cities in campaignsDistricts with `isActive = 1`<br>• regions: `RPT_LK_Regions_SelectAll(campaign, city)`, `isActive = 1`<br>• districts: `RPT_LK_Districts_SelectAll(campaign, city, region)`; when region = -99 the city filter is **ignored** (operator precedence bug, D-16) | SP:RPT_LK_*_SelectAll | cities, regions, districts |
| RPT-079 | Chains dropdown: All = -99, Execlusive = -88, Not Included = -77, then the chains. Outlet types: "All Outlets" = -99. Outlets: All = -99, filtered by city, region and district with `isActive = 1`. Outlets are **not** filtered by campaign. | `CS/DataService.cs`, SP:RPT_LK_Outlets_SelectAll | chains, outlets |
| RPT-080 | Display type: 1 = Pie/Line, 2 = Bar (default), 21 = Detailed Report. "Grouped By" / "Labeled By": 1 = Producer, 3 = Brand, 4 = Product. | `CS/CustomizedReports/*.aspx` | — |
| RPT-081 | SSRS report path = `"/RetailAuditReports/" + RPT_LKP_ReportTemplate(reportId, presentationFormId, surveyId).reportTemplateKey`. The lookup is reports → reportTypes → reportTemplates (surveyId) → reportTemplatesPresentations (presentationFormId). `isActive` and `isDefault` are **not** filtered, and the code takes the first row. | `CS/CustomizedReports/*.cs`, SP:RPT_LKP_ReportTemplate | reportTemplates |
| RPT-082 | Answer mapping: dropdown value `"33"` becomes `"نعم"` (Yes) and `"34"` becomes `"لا"` (No). Any other value passes the choice text through. | `CS/CustomizedReports/*.cs` | — |
| RPT-083 | **Producers:**<br>• producer list = `BE_CampaignsManufacturers_SelectbyCampaignId(campaignId, surveyId = 1)`<br>• `manufacturerId` param = `"id,id,"` of the checked producers<br>• client-side validation requires at least one producer and highlights empty visible selects<br>• Answer default `"0"`; calc method from the dropdown, default 1 | `CS/CustomizedReports/Manufacturers*.cs`, ManufacturerControllerEn | campaignsManufacturers |
| RPT-084 | `BE_CampaignsManufacturers_SelectbyCampaignId(@CampaignId, @surveyId)` by surveyId:<br>• 1: all campaign manufacturers<br>• 3: only those with a brand in campaignsBrands<br>• 4: only those with a product in campaignsProducts<br>• any other value: nothing | SP:BE_CampaignsManufacturers_SelectbyCampaignId | campaignsManufacturers |
| RPT-085 | **Brands:** manufacturer list (surveyId 3) → brands from `BE_CampaignsBrands_SelectbyCampaignIdManufacturerId`; with surveyId 4 the brand must also have a product in the campaign. Brand header name = `RPT_LKP_Brands_GetByIds(headerGroupedBy, ids)`: 3 → brandNameEN, 1 → manufacturerNameEN, any other value → no row. **Defects:** outletId and outletTypeId are never read (always -99), calc method is always `"1"`, and the answer is `""` unless the value is 33 or 34 (D-11). | `CS/CustomizedReports/Brands*.cs`, SPs | campaignsBrands |
| RPT-086 | **Products cascade:**<br>• manufacturer → brand → products from `BE_CampaignsProducts_SelectbyCampaignIdBrandId`<br>• inner join to packs (products without a pack are dropped)<br>• ordered by packTypeId, roundedSize, packUseId<br>• the list is client-filtered by category and packUse | SP:BE_CampaignsProducts_SelectbyCampaignIdBrandId, ProductControlelrEn | campaignsProducts |
| RPT-087 | **Products, derived parameters:**<br>• `classificationId` / `segmentId` = `BE_ReportParameterValue_GetClassification/GetSegment(productIds)`, returning `'-99'` if the products span more than one value<br>• `categoryId` = `RPT_Categories_ByProductIds` (-99 if more than one); if not -99, the category name is `"segment - classification - category"`<br>• `packUseId` = `RPT_PackUses_ByProductIds` (-99 if more than one)<br>• classificationId and segmentId are then **reset to -99** before the report is called<br>• industryId = -99 | `CS/CustomizedReports/Products*.cs`, SPs | products |
| RPT-088 | Products: product header = `RPT_LKP_Products_GetByIds(ids, headerGroupedBy)`. 4 → product name with EN→AR fallback, 3 → brandNameEN, 1 → manufacturerNameEN, always in a column named `productname`. Answer default `"نعم"`; the answer value is `drpAnswer.SelectedValue`. The page uses `"0"` as its "all" sentinel, unlike `-99` elsewhere (D-14). | `CS/CustomizedReports/Products*.cs` | products |
| RPT-089 | `chainName` gets the outlet name appended only if the outlet name is English alphanumeric. | `CS/CustomizedReports/*.cs` | — |
| RPT-090 | **Visits Log:**<br>• deals from `BinddealsEn_VisitLog`: All = -99, **all deals, unscoped**<br>• campaigns: -99 = all campaigns<br>• dates parsed with ru-RU culture; end date + 1 day - 1 second; sent as `MM/dd/yyyy HH:mm:ss`<br>• `districtId` is never assigned (always -99)<br>• `headerDate` = `"dd/MM/yyyy to dd/MM/yyyy"`; `dealName` = `"deal - campaign"`<br>• report `/RetailAuditReports/VisitLog` on `http://localhost/ReportServer` | `CS/CustomizedReports/VisitsLog.aspx.cs` | visits |
| RPT-091 | **Surveyors Follow-Up:**<br>• deals unscoped; schedules from/to<br>• employees from `RPT_Employees_SelectByCampaign` (distinct active employees with any visit in the campaign); All = -99<br>• the Total/Daily dropdown is not passed<br>• report `/RetailAuditReports/Followup` with params employeeId, employeeName, from/to schedule ids and names, campaignId, dealName | `CS/CustomizedReports/FollowUp.aspx.cs`, SP:RPT_Employees_SelectByCampaign | employees |
| RPT-092 | The user controls that drive the cascades store `CampaignId` in a **static** field, which is shared across all concurrent users (D-12). | `CS/CustomizedReports/*Controller*.ascx.cs` | — |
| RPT-093 | ReportViewer runs in remote mode against `http://localhost/ReportServer` with no explicit credentials (the app-pool identity). Parameters are passed as strings. | `CS/CustomizedReports/*.cs` | — |

### 2.5 SSRS report semantics (shared by most RDLs)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-100 | Every RDL uses the shared data source `RetailAuditDb`. Every dataset is a stored procedure (`CommandType = StoredProcedure`). | `RR/*.rdl`, `RR/RetailAuditDb.rds` | — |
| RPT-101 | Standard RDL parameter set (37 parameters):<br>• answer, presentationFormId, calculationMethodId, groupedBy<br>• campaignId, cityId, regionId, districtId, chainId, outletTypeId, outletId<br>• manufacturerId, brandId, productId, classificationId, categoryId, packUseId, segmentId, industryId, questionId<br>• fromScheduleId, toScheduleId, fromPeriodId, toPeriodId, startDate, endDate<br>• display-only names: cityName, regionName, districtName, chainName, outletTypeName, questionName, productName, packUseName, categoryName, fromScheduleName, toScheduleName | `RR/*_Chart.rdl`, `RR/*_Detail.rdl` | — |
| RPT-102 | Time-axis grouping in charts: group by `scheduleId` if `fromScheduleId <> -99`; else by `periodId` if `fromPeriodId <> -99`; else no time group (date mode). The label is `monthName + str(year)` for schedules and `periodNameEN` for periods. | All `*_Chart.rdl` | — |
| RPT-103 | Series grouping in charts: `groupedBy` 1 → manufacturerId (label manufacturerName); 3 → brandId (label `manufacturerName + " - " + brandName`); otherwise productId (label productName). | All `*_Chart.rdl` | — |
| RPT-104 | Chart type toggle: the Line/Pie chart is hidden when `presentationFormId <> 1`, and the Bar chart is hidden when `presentationFormId <> 2`. | All `*_Chart.rdl` | — |
| RPT-105 | Number format: calc 1 uses `"0.00%"` (or `"0%"`); calc 2 uses `"0;(0)"`. In Shares, Total_Shares and Percent, percentage-only elements are hidden when `calculationMethodId = 2`. | `RR/*_Chart.rdl` | — |
| RPT-106 | Detail rows show a "date" column: `endTime` in date mode, `periodNameEN` in period mode, `monthName + str(year)` in schedule mode. A row number is shown with `RowNumber()`. | All `*_Detail.rdl` | — |
| RPT-107 | Yes/No display: Arabic `نعم` is shown as `"Yes"` and anything else as `"No"`, e.g. `IIF(warmShelf="نعم","Yes","No")`. | Products_Availability_Detail, Products_MustHave_Detail | — |
| RPT-108 | **Availability % (product chart)** = `CountDistinct(visitId) / OutletCount`. The series header is "Available" when the answer is `نعم`, otherwise "Not Available". Data comes from `RPT_Products_Avilabilty_Chart`: per visit and product, `warmShelf` / `coldShelf` default to `'لا'`. Answer = Yes keeps rows available on the warm **or** cold shelf; answer = No keeps rows that are No on **both**. | RR/Products_Availability_Chart.rdl, SP | productsSurveys |
| RPT-109 | **Must-Have:**<br>• per visit: `MustHavePercentage = ROUND(#listed products present (warm or cold, answer = @answer) / #products in the list, 2)`<br>• buckets: `≤0.249` → "0 - 25%", `≤0.499` → "25% - 50%", `≤0.749` → "50% - 75%", `≤0.999` → "75% - 99%", `=1` → "100%"<br>• the chart groups by bucket; average = `Sum(MustHavePercentage) / CountRows()`<br>• visits with no listed product present are excluded | SP:RPT_Products_MustHave_Chart, RR/Products_MustHave_Chart.rdl | productsSurveys |
| RPT-110 | **Share of shelf (single question):** values are `SUM(answer as float)` within the visit.<br>• grouped by manufacturer: `Sum(TotalManufacturersViews) / Sum(TotalSegments)`<br>• grouped by brand: `TotalBrandsViews / TotalSegments`<br>• grouped by product: `TotalProductsViews / TotalSegments`<br>The pie label is `"(#PERCENT) name"`. | RR/Products_Shares_Chart.rdl, RR/Brands_Shares_*.rdl, SPs | productsSurveys, brandsSurveys |
| RPT-111 | **Total share (warm + cold, two questions "q1,q2"):** `(Warm + Cold views of the entity) / (TotalSegmentsWarmViews + TotalSegmentsColdViews)`. | RR/Products_Total_Shares_*.rdl, RR/Brands_Total_Shares_*.rdl | productsSurveys |
| RPT-112 | **Percent reports (two questions):**<br>• Products: `Sum(Answer2) / Sum(answer1)`, where answer1 = SUM of q2 and Answer2 = SUM of q1 per visit<br>• Manufacturers detail: `iif(sum(a1) = 0, 0, sum(a2) / sum(a1))`<br>• the brand SP reverses the order of q1 and q2 relative to the manufacturer SP | RR/*_Percent_*.rdl, SPs | surveys |
| RPT-113 | **Multiple-choice charts:** calc 1 → `Sum(Expr1) / OutletCount` per answer; calc 2 → `Sum(Expr1)`. The answer filter is `@Answer = '-99' OR answer = @Answer`, using the Arabic value. | Manufacturers/Brands/Products_MultiVal_Chart.rdl, SPs | surveys |
| RPT-114 | **YesNo charts:**<br>• Products and Brands: value = `CountDistinct(visitId)`, with % = value / OutletCount when calc = 1<br>• Manufacturers: `SUM(answer)`<br>• the answer filter is required (no -99) | RR/*_YesNo_Chart.rdl, SPs | surveys |
| RPT-115 | NumVal and Sum reports: the SP returns raw numeric answers per visit, and the RDL aggregates them with `Sum(answer)`. The Sum SPs accept a comma list of questions. Integer conversion of answers is required. | RR/*_NumVal_*.rdl, RR/*_Sum_*.rdl | surveys |
| RPT-116 | **Price:** the chart groups by the answer string (`answer + ' EGP'`). The category with `"0 EGP"` is hidden. Detail shows `str(answer) + " EGP"`. The currency is hardcoded to EGP. | RR/Products_Price_*.rdl, SP:RPT_Product_Price_Chart | productsSurveys |
| RPT-117 | **Coolers count:** `CoolerCount` per outlet, schedule and manufacturer = COUNT DISTINCT outlets with `isCoolerAnswer = 1`. It is 0 or 1 ("has cooler"), not a number of coolers. | SP:RPT_Manufacturer_Cooler_Count_Chart | manufacturersSurveys |
| RPT-118 | **Visit Log:**<br>• header `"Number of Visits :" + CountDistinct(visitId)`; one row per completed visit (`statusId = 3`) in the filters, with employee, times, geography, outlet, chain and type<br>• sub-reports per visit: VisitLog_Manufacturers (answers with `isCoolerAnswer = 0`, which embeds VisitLog_Coolers per manufacturer with `isCoolerAnswer = 1`, grouped by `coolerEntityNo` and labelled `"{manufacturer} - Cooler Number {n}"`), VisitLog_Brands and VisitLog_Products<br>• answers are shown as `ISNULL(NULLIF(answerEN,''),answer)` | RR/VisitLog*.rdl, SP:RPT_VisitLog_Detail, RPT_VistLog_* | visits, surveys |
| RPT-119 | **Follow-up:** a bar chart by employeeName. For each employee and schedule: `DoneVisitCount` = COUNT DISTINCT visits with `statusId = 3`; `NotDoneVisitCount` = the same with `statusId <> 3`. The schedule range is mandatory, `employeeId = -99` means all, and `@campaignId` is **ignored**. | RR/Followup.rdl, SP:RPT_Employees_Followup | visits, visitDetails |

### 2.6 Reporting site (Arabic, internal)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-120 | `RS/Web.config` has `authentication mode="None"`. The `<authorization>` block in `RS/Reports/Web.config` is **commented out**, so every report page is anonymous (D-08). | `RS/Web.config`, `RS/Reports/Web.config` | — |
| RPT-121 | The reporting-site login only supports employees. A customer user crashes on `Rows[0]`. Messages are in Arabic. | `RS/Account/Login.aspx.cs` | employees |
| RPT-122 | Menu: Products, Brands, Manufacturers, Visits and Follow-up reports. `ReportsMenu` links to `http://retailsrv.cloudapp.net/Reporting/Reports/...` (a hardcoded host). | `RS/Site.master`, `RS/ReportsMenu` | — |
| RPT-123 | DataLayer dropdowns insert `"0"` = `"الكل"` (all) or `"اختر"` (choose). Sources: SelectAllOutletsTypes, SelectAllChains, RPT_GetOutletByForegin, RPT_GetEmployeesDropDown, RPT_VisitSchedule_Selector, RPT_Allmanufacturers, RPT_ManufacturersQuestions, RPT_BrandsSelector, RPT_SelectIndustries, RPT_SelectSegments, RPT_MainCategory, RPT_SubCategory, RPT_SelectBrands, RPT_BrandsQuestions, RPT_SelectpackUses, RPT_SelectpackTypes, RPT_SelectPackSize, RPT_SelectProductQuestions and RPT_GetReportType_Questions. `QuestionType` returns `"0"` when there is none. | `RS/App_Code/DataLayer.cs` | lookups |
| RPT-124 | Reporting DataService uses `"الكل"` = -99. Chains: -99, -88 `"حصري"` (exclusive), -77 `"بدون سلسه"` (no chain). Main categories add `"غير محدد"` (unspecified) = -1. Periods placeholder: `" حدد الفترة"` = -99. Campaign lists are **unscoped** (all campaigns). | `RS/App_Code/DataService.cs` | — |
| RPT-125 | Reporting `BindDisplay`: for question types 1 and 2 the options are `"نسبة"` (percentage) = 2 and `"عدد"` (count) = 1. For synthetic questions -9 and -6 the values are **reversed**: نسبة = 1, عدد = 2. | `RS/App_Code/DataService.cs` | — |
| RPT-126 | Reporting `BindAnswer`: type 1 shows the choices plus `الكل` = -99. Type 2, -9 and -6 show نعم / لا only. | `RS/App_Code/DataService.cs` | choices |
| RPT-127 | Reporting ManufacturersSurvey: same parameters as the client page, except the campaign defaults to -99, specific dates are passed as raw text (**no** end-of-day adjustment), and calc comes from `DropDownList3`. The validation error is `"يجب إختيار مصنع علي الأقل"` ("select at least one manufacturer"). | `RS/Reports/ManufacturersSurvey.aspx.cs` | — |
| RPT-128 | Reporting BrandsSurvey and ProductsSurvey work like the client versions. Products uses `"0"` sentinels and takes the answer from the **text** of `DropDownList4`. | `RS/Reports/*Survey.aspx.cs` | — |
| RPT-129 | Reporting VisitsLog: the end date is the date only (**no** +1 day), formatted `MM/dd/yyyy`. Visits on the end date after 00:00 are excluded, unlike the client version (RPT-090). | `RS/Reports/VisitsLog.aspx.cs` | — |
| RPT-130 | Reporting FollowUp behaves the same as the client FollowUp page. | `RS/Reports/FollowUp.aspx.cs` | — |
| RPT-131 | Synthetic question ids. Manufacturer: -9 "Total shelf availability", -6 "Illegal shelf percentage", -7 "Empty shelf percentage". Brand: -1 warm shelf, -2 cold shelf, -3 total shelf share. Product: -1 warm, -2 cold, -3 total share of shelf, -4 total shelf faces, -6 any availability. **-6 means different things for manufacturer and product.** | `RS/App_Code/DataService.cs` | — |
| RPT-132 | **Batch manufacturer rendering** (`Manufacture_new.aspx`):<br>• reads an Excel sheet whose columns are manufacturerId, questionId, From/ToScheduleId, outletId, chainId, outletTypeId, districtId, regionId, cityId and names<br>• renders each row through SOAP `ReportExecution2005` as `WORDOPENXML` to `/ReportOutput/{city}_{district}_{n}_{serial}.docx`<br>• question 68 → ReportId 11; questions 53 and 60 → ReportId 11, chart 4, answer -99; default answer `"نعم"`, chart 2<br>• report path: questions 23, 33, 36, 68 → `rpt_ManuSurv_YesNo_M`; 26, 35, 39 → `rpt_ManuSurv_NumVal_M`; 53, 60 → `rpt_ManuSurv_Cool_MultiVal_M`. **These RDLs are not in the current project.** | `RS/Reports/Manufacture_new.aspx.cs` | — |
| RPT-133 | **Batch product rendering** (`products_rpt_new.aspx`):<br>• 36-column Excel: brandId, manufacturerId, questionId, packUseId, packTypeId, packId, categoryId, categoryId2, segmentId, industryId, From/ToScheduleId, outletId, chainId, outletTypeId, districtId, regionId, cityId and names<br>• "Any Availability" → -6 (chart 4, reportId 150, `rpt_ProdSurv_TotAvailable_M`); "Total Shelf Faces" → -4 (reportId 5, `rpt_ProdSurv_TotFaces_M`); anything else → reportId 2, `rpt_ProdSurv_YesNo_M`<br>• brandId is used only if it contains `"-"`; answer `"نعم"` | `RS/Reports/products_rpt_new.aspx.cs` | — |
| RPT-134 | `ProductAvailabilty_Auto` uses ReportViewer with `rpt_ProdSurv_YesNo_M`, `Detail = 1` and `PackSizeName = "الكل"`. `Sample/Survey001` uses `rpt_Visit_Sample`. Both point at hardcoded private-IP report servers. | `RS/Reports/ProductAvailabilty_Auto.aspx.cs`, `RS/Sample/Survey001.aspx.cs` | — |
| RPT-135 | **Outlet Excel import** (`outletimport.aspx`):<br>• columns: Chain, Outlet Name, Outlet Name English, Address, Outlet Type, Tel, Fax, Contact Person, Contact Tel, Contact Email, District, Grade, remarks<br>• required: Outlet Name, Outlet Type, District<br>• chain, type and district are resolved by **exact Arabic name** (`RPT_Chains_GetByChainName`, `RPT_OutletTypes_GetByTypeName`, `RPT_Districts_GetByDistrictName`); a failed lookup is an error row<br>• duplicate = same outlet name + districtId (`RPT_Outlets_Check_ByOutletNameDistrictId`), reported as "Outlet is already existing."<br>• insert `RPT_Outlet_Insert_Batch` with `isActive = 1`, `creatorUserId` = the current user, `creationDate` = now<br>• failures are written to `Outlets_Issues_ddMMyyyyHHmmss.xlsx` with an `ErrorReason` column<br>• the uploaded file is saved to `~/Excel/` under the client-supplied name | `RS/outletimport.aspx.cs`, SPs | outlets |

### 2.7 Report SP filter template (applies to RPT_* report SPs unless noted in section 5)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| RPT-140 | Geography: `(@cityId=-99 OR regions.cityId=@cityId) AND (@regionId=-99 OR districts.regionId=@regionId) AND (@districtId=-99 OR outlets.districtId=@districtId)`. | RPT_* SPs | outlets, districts, regions |
| RPT-141 | Chain: `((@chainId=-99 OR outlets.chainId=@chainId) OR (@chainId=-88 AND outlets.chainId IS NOT NULL) OR (@chainId=-77 AND outlets.chainId IS NULL))`. `RPT_Product_Percent_Detail` and `RPT_Product_Shelf_Share_All_*` support only -99 or a specific chain. | RPT_* SPs | outlets |
| RPT-142 | Outlet and type: `(@outletTypeId=-99 OR outlets.outletTypeId=@outletTypeId) AND (@outletId=-99 OR outlets.outletId=@outletId)`. | RPT_* SPs | outlets |
| RPT-143 | Entity lists: `(@manufacturerId='-99' OR manufacturerId IN rpt_FnSplit(@manufacturerId))`, and the same for brandId and productId. `rpt_FnSplit` splits on `,`, trims each item and returns `nvarchar(10)` (longer tokens are truncated). | RPT_* SPs, FN:rpt_FnSplit | — |
| RPT-144 | Product attribute filters, each -99 = all: categoryId (`products.categoryId`), packUseId (`packs.packUseId`), industryId, and segmentId (`classifications.segmentId`; the share SPs use `brands.segmentId` instead). classificationId is used only in the YesNo, Availability, MustHave, ShelfFaces and Shares SPs. | Product SPs | products |
| RPT-145 | Campaign: `(@campaignId=-99 OR campaignsX.campaignId=@campaignId)`, where X is the entity link table (campaignsManufacturers, campaignsBrands or campaignsProducts), **not** the visit's campaign. Brands NumVal, Percent, Sum, Shares and Total_Shares and Product Shares use a strict `campaigns.campaignId=@campaignId`, so `-99` returns no rows. | RPT_* SPs | campaigns |
| RPT-146 | Dates: all three modes are ANDed and each is skipped when it holds its sentinel:<br>`(@fromScheduleId=-99 OR scheduleId>=@fromScheduleId) AND (@toScheduleId=-99 OR scheduleId<=@toScheduleId) AND (@fromPeriodId=-99 OR periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR periodId<=@toPeriodId) AND (@startDate='09/09/1900' OR endTime>=@startDate) AND (@endDate='09/09/1900' OR endTime<=@endDate)`<br>Schedule and period ranges compare **ids**, which assumes ids increase with time. | RPT_* SPs | visits, visitDetails |
| RPT-147 | Period membership is derived from the date: `LEFT JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime`. Visits carry no periodId. Choosing a period filter drops visits that fall outside every period. | RPT_* SPs | periods |
| RPT-148 | Question pair parameter `"q1,q2"`: q1 = the text before the first comma (warm shelf), q2 = the text after it (cold shelf). With no comma, q1 = `''` and q2 = the whole string. Used by Availability, Percent, MustHave, ShelfFaces and Total_Share. | RPT_* SPs | questions |
| RPT-149 | Question types: 1 = multiple choice, 2 = yes/no, 3 and 4 = numeric. The manufacturer MultiVal SPs filter type 1, YesNo filters type 2, and NumVal/Sum filter types 3 and 4. | RPT_Manufacture*/Manufacturer* SPs | questions |
| RPT-150 | The answer filter is always on the **Arabic** `answer` column (`نعم` / `لا` / choiceText). `answerEN` is display only. | RPT_* SPs | surveys |
| RPT-151 | Name localisation: `ISNULL(NULLIF(CAST(xNameEN AS nvarchar),''), xName)`. The CAST with no length truncates names to 30 characters in the Detail SPs. | RPT_* SPs | — |
| RPT-152 | `OutletCount` (percentage denominator) is defined differently in almost every SP. The definitions include COUNT of visit rows, COUNT DISTINCT visitId, per-schedule, all-time, with or without campaign, and with or without product/question restriction. See section 5. **The rewrite must define one canonical denominator** (Open question Q1). | RPT_* SPs | visits |

---

## 3. SSRS report inventory (66 RDL)

Deployment pattern: the project `RR/RetailReports.rptproj` has three configurations: Debug, DebugLocal and Release. Their `TargetServerURL` values are `http://localhost/reportserver` (2 configurations) and `http://edge.centralus.cloudapp.azure.com/reportserver` (1 configuration). The data source folder is `Data Sources` and the dataset folder is `Datasets`. The apps reference reports at `/RetailAuditReports/<reportTemplateKey>`.

The shared data source `RR/RetailAuditDb.rds` uses `Data Source=.;Initial Catalog=RetailAuditorDB_R02` with **Integrated Security**, so there is no stored password.

"Std37" means the standard 37 parameters (RPT-101). "Old48" means the old-style 48-parameter set: cityId, regionId, districtId, chainId, outletTypeId, outletId, fromscheduleId, toscheduleId, brandId, categoryId, manufactureId, packtypeId, packusageId, packId, segmentId, industryId, questionId, plus Arabic names, chartId, reportId, answer, questionId1, questionId2, column1-3, Detail, packtypeName, PackSizeName, scheduleID and classificationId.

| # | File | Purpose | Parameters | Datasets / SPs | Key calculations / layout |
|---|---|---|---|---|---|
| 1 | `--Brand_Faces_Chart.rdl` | Legacy (disabled by the `--` prefix): brand shelf-faces chart | Old48 | RPT_CompetitveBrand_Shelf_All (**SP missing from schema**) | Series = brand, or manufacturer if brandId = -99; Arabic `"الكل"` is suppressed in the header; chartId 1/2 |
| 2 | `--Products_Shelves_All_Chart.rdl` | Legacy: product share of shelf (warm/cold) chart | Old48 | RPT_Product_Shelf_Share_All_Chart | Uses hardcoded questions 42 (warm faces) and 46 (cold faces); share = ProductsViews / SegmentsViews |
| 3 | `--Products_Shelves_All_Detail.rdl` | Legacy: product share of shelf table | Old48 | Product_Shelf_Share_All_Table (exists as RPT_Product_Shelf_Share_All_Table, identical to the Chart SP) | Warm and cold views; Detail param toggles visibility |
| 4 | `--Products_Shelves_Faces_Chart_All.rdl` | Legacy: shelf faces chart | Old48 | RPT_Products_ShelfFaces_All_Chart | Q1 = warm faces, Q2 = cold faces |
| 5 | `Brand_Faces_Detail.rdl` | Brand shelf-faces table (old style) | Old48 | RPT_CompetitveBrand_Shelf_All (**missing**) | Arabic header; `"الكل"` suppressed |
| 6 | `Brands_MultiVal_Chart.rdl` | Brand multiple-choice question chart | Std37 | RPT_Brand_MultipleChoice_Chart | calc 1: `Expr1 / OutletCount`; else `Expr1`; series per answer |
| 7 | `Brands_MultiVal_Detail.rdl` | Brand multiple-choice detail | Std37 | RPT_Brands_MultipleChoice_Detail | Rows per visit and answer; date column per RPT-106 |
| 8 | `Brands_NumVal_Chart - Backup (2).rdl` | Backup copy (not deployed by the app) | Std37 | RPT_Brands_Numval_Chart | Same as #11 |
| 9 | `Brands_NumVal_Chart - Backup (3).rdl` | Backup copy | Std37 | RPT_Brands_Numval_Chart | Same as #11 |
| 10 | `Brands_NumVal_Chart - Backup.rdl` | Backup copy | Std37 | RPT_Brands_Numval_Chart | Same as #11 |
| 11 | `Brands_NumVal_Chart.rdl` | Brand numeric-answer chart | Std37 | RPT_Brands_Numval_Chart | `Sum(answer)` per time × brand; Line/Bar toggle |
| 12 | `Brands_NumVal_Detail.rdl` | Brand numeric detail | Std37 | RPT_Brands_NumVal_Detail | Raw answer per visit |
| 13 | `Brands_Percent_Chart.rdl` | Brand ratio of two questions | Std37 (questionId = "q1,q2") | RPT_Brands_Percent_Chart | answer1 (q2 sum) and Answer2 (q1 sum); ratio computed in the RDL |
| 14 | `Brands_Percent_Detail.rdl` | Brand ratio detail | Std37 | RPT_Brands_Percent_Detail | answer1 and Answer2 per visit |
| 15 | `Brands_Shares_Chart.rdl` | Brand share of shelf (pie) | Std37 | RPT_Brands_Shares_Chart | `"#PERCENT"` pie; TotalBrandsViews / TotalSegments |
| 16 | `Brands_Shares_Detail.rdl` | Brand share detail | Std37 | RPT_Brands_Shares_Details | TotalBrandsViews / TotalSegments per visit |
| 17 | `Brands_Sum_Chart.rdl` | Brand sum of numeric question list | Std37 | RPT_Brands_Sum_Chart (file `RPT_Brands_SUM_Chart.sql`) | `Sum(answer)` |
| 18 | `Brands_Sum_Detail.rdl` | Brand sum detail | Std37 | RPT_Brands_Sum_Detail | Per visit sum |
| 19 | `Brands_Total_Shares_Chart.rdl` | Brand warm + cold total share (pie) | Std37 (q pair) | RPT_Brands_Total_Shares_Chart | (BrandsWarm + BrandsCold) / (SegmentsWarm + SegmentsCold) |
| 20 | `Brands_Total_Shares_Detail.rdl` | Brand total share detail | Std37 | RPT_Brands_Total_Shares_Detail | Same ratio per visit |
| 21 | `Brands_YesNo_Chart.rdl` | Brand yes/no chart | Std37 | RPT_Brand_YesNo_Chart | `CountDistinct(visitId)`; % = / OutletCount when calc = 1 |
| 22 | `Brands_YesNo_Detail.rdl` | Brand yes/no detail | Std37 | RPT_brand_YesNo_Detail | Per visit answer, plus outlet/chain/type |
| 23 | `Followup.rdl` | Surveyor follow-up | employeeId, employeeName, from/toScheduleId and names, campaignId, dealName | RPT_Employees_Followup | Bar by employee: Done (status 3) vs NotDone (status ≠ 3) visits per schedule |
| 24 | `Manufacturers_Availability_Chart.rdl` | Manufacturer availability (warm/cold) | Std37 (q pair) | RPT_Manufacturer_Avilabilty_Chart | `Count(visitId)`; label `"manufacturer - answer"`; Yes = warm OR cold |
| 25 | `Manufacturers_Availability_Detail.rdl` | Manufacturer availability detail | Std37 | RPT_Manufacturer_Avilabilty_Detail | warmShelf and coldShelf per visit (default `لا`) |
| 26 | `Manufacturers_CoolersCount_Chart.rdl` | Outlets with manufacturer cooler | Std37 | RPT_Manufacturer_Cooler_Count_Chart | Sum of CoolerCount (0/1 per outlet × schedule) |
| 27 | `Manufacturers_CoolersCount_Detail.rdl` | Cooler detail | Std37 | RPT_Manufacturer_Cooler_Count_Detail (**SP missing from schema**) | Per outlet |
| 28 | `Manufacturers_MultiVal_Chart.rdl` | Manufacturer multiple-choice chart | Std37 | rpt_Manufacture_MultipleChoice_Chart | calc 1: `Sum(Expr1) / OutletCount`; else Sum(Expr1) |
| 29 | `Manufacturers_MultiVal_Detail.rdl` | Manufacturer multiple-choice detail | Std37 | RPT_Manufacture_MultipleChoice_Detail | Per visit answer |
| 30 | `Manufacturers_Note_Detail.rdl` | Manufacturer free-text/numeric note detail | Std37 | RPT_Manufacturer_NumVal_Detail | Raw answer listing |
| 31 | `Manufacturers_NumVal_Chart.rdl` | Manufacturer numeric chart | Std37 | RPT_Manufacturer_NumVal_Chart | Sum(answer) |
| 32 | `Manufacturers_NumVal_Detail.rdl` | Manufacturer numeric detail | Std37 | RPT_Manufacturer_NumVal_Detail | Raw answer |
| 33 | `Manufacturers_Percent_Chart.rdl` | Manufacturer ratio q1/q2 | Std37 (q pair) | RPT_Manufacturer_Percent_Chart | questionAnswer1 / questionAnswer2 |
| 34 | `Manufacturers_Percent_Detail.rdl` | Manufacturer ratio detail | Std37 | RPT_Manufacturer_Percent_Detail | `iif(sum(a1)=0, 0, sum(a2)/sum(a1))` |
| 35 | `Manufacturers_Sum_Chart.rdl` | Manufacturer sum chart | Std37 (q list) | RPT_Manufacturer_Sum_Chart | Sum(answer) |
| 36 | `Manufacturers_Sum_Detail.rdl` | Manufacturer sum detail | Std37 | RPT_Manufacturer_Sum_Detail | Per visit sum |
| 37 | `Manufacturers_YesNo_Chart.rdl` | Manufacturer yes/no chart | Std37 | rpt_Manufacture_YesNo_Chart | SUM(answer) (answer = 1 per visit); % = / OutletCount |
| 38 | `Manufacturers_YesNo_Detail.rdl` | Manufacturer yes/no detail | Std37 | RPT_Manufacture_YesNo_Detail | Per visit |
| 39 | `Products_Availability_Chart.rdl` | Product availability % | Std37 (q pair) | RPT_Products_Avilabilty_Chart | `CountDistinct(visitId) / OutletCount`; header Available / Not Available |
| 40 | `Products_Availability_Detail.rdl` | Product availability detail | Std37 | RPT_Products_Avilabilty_Detail | warm/cold `نعم` → Yes |
| 41 | `Products_MultiVal_Chart.rdl` | Product multiple-choice chart | Std37 | RPT_Product_MultipleChoice_Chart | calc 1: `Expr1 / OutletCount` |
| 42 | `Products_MultiVal_Detail.rdl` | Product multiple-choice detail | Std37 | RPT_Product_MultipleChoice_Detail | Per visit |
| 43 | `Products_MustHave_Chart.rdl` | Must-have compliance distribution | Std37 (q pair, product list) | RPT_Products_MustHave_Chart | Grouped by MustHaveRange; avg = `Sum(MustHavePercentage) / CountRows` (RPT-109) |
| 44 | `Products_MustHave_Detail.rdl` | Must-have detail | Std37 | RPT_Products_MustHave_Detail | warm/cold Yes/No per visit and product |
| 45 | `Products_NumVal_Chart.rdl` | Product numeric chart | Std37 | RPT_Product_NumVal_Chart | Line; time × entity |
| 46 | `Products_NumVal_Detail.rdl` | Product numeric detail | Std37 | RPT_Product_NumVal_Detail | Raw answer |
| 47 | `Products_Percent_Chart.rdl` | Product ratio q1/q2 | Std37 (q pair) | RPT_Product_Percent_Chart | `Sum(Answer2) / Sum(answer1)`; grouped by schedule only |
| 48 | `Products_Percent_Detail.rdl` | Product ratio detail | Std37 | RPT_Product_Percent_Detail | `Answer2 / answer1` per row (no zero guard) |
| 49 | `Products_Price_Chart.rdl` | Price-point distribution | Std37 | RPT_Product_Price_Chart | Group by answer (`"x EGP"`); `"0 EGP"` hidden |
| 50 | `Products_Price_Detail.rdl` | Price detail | Std37 | RPT_Product_Price_Details | Grouped by outlet, product; `str(answer) + " EGP"` |
| 51 | `Products_Price_Details.rdl` | Duplicate price report (chart dataset) | Std37 | RPT_Product_Price_Chart | Same grouping as #49 |
| 52 | `Products_Shares_Chart.rdl` | Product share of shelf (pie and table) | Std37 | RPT_Product_Shares_Chart | Views by groupedBy / TotalSegments; `"(#PERCENT)"` label; elements hidden per mode and calc |
| 53 | `Products_Shares_Detail.rdl` | Product share detail | Std37 | RPT_Product_Shares_Detail | `TotalProductsViews / TotalSegments` |
| 54 | `Products_Sum_Chart.rdl` | Product sum chart | Std37 (q list) | RPT_Product_Sum_Chart | Line |
| 55 | `Products_Sum_Detail.rdl` | Product sum detail | Std37 | RPT_Product_Sum_Detail | `Sum(answer)` |
| 56 | `Products_Total_Faces_Chart.rdl` | Total shelf faces | Std37 (q pair) | RPT_Products_ShelfFaces_All_Chart | Line; Q1 + Q2 faces |
| 57 | `Products_Total_Faces_Detail.rdl` | Total faces table (old style) | Old48 | Product_Shelf_Share_All_Table → RPT_Product_Shelf_Share_All_Table | `TotalProductsWarmViews + TotalProductsColdViews`; HTML header; hidden unless Detail = 1 |
| 58 | `Products_Total_Shares_Chart.rdl` | Product total (warm + cold) share | Std37 (q pair) | RPT_Products_Total_Share_Chart | (Warm + Cold entity views) / (SegWarm + SegCold) per groupedBy |
| 59 | `Products_Total_Shares_Detail.rdl` | Total share detail | Std37 | RPT_Products_Total_Share_Details | Same ratio per row |
| 60 | `Products_YesNo_Chart.rdl` | Product yes/no | Std37 | RPT_Product_YesNo_Chart | `CountDistinct(visitId)`; % = / OutletCount (format by calc) |
| 61 | `Products_YesNo_Detail.rdl` | Product yes/no detail | Std37 | RPT_Product_YesNo_Detail | Per visit |
| 62 | `VisitLog.rdl` | Visit log with nested answers | campaignId, cityId, regionId, districtId, chainId, outletTypeId, outletId, startDate, endDate, names, headerDate, dealName | RPT_VisitLog_Detail | `"Number of Visits :" + CountDistinct(visitId)`; sub-reports #63, #65 and #66 per visitId |
| 63 | `VisitLog_Brands.rdl` | Sub-report: brand answers in a visit | visitId | RPT_VistLog_Brands_Detail | Group by brandId |
| 64 | `VisitLog_Coolers.rdl` | Sub-report: cooler answers | visitId, manufacturerId | RPT_VistLog_Manufacture_Cooler_Detail | Group by coolerEntityNo; label `"{mfr} - Cooler Number {n}"` |
| 65 | `VisitLog_Manufacturers.rdl` | Sub-report: manufacturer answers | visitId | RPT_VistLog_Manufacturer_Detail | Group by manufacturerId; embeds #64 |
| 66 | `VisitLog_Products.rdl` | Sub-report: product answers | visitId | RPT_VistLog_products_Detail | Group by productId |

**Shared datasets (.rsd, 18):**
- `rpt_Manufacture_MultipleChoice_Chart`, `Dashboard_Manufacture_MultipleChoice_Chart`, `New_DataSet_ManuDoorNumber1/2` → `RPT_Manufacture_MultipleChoice_Chart`
- `Dashboard_Manufacturer_YesNo`, `New_DataSet_ManuHotZone`, `New_DataSet_ManuYesNo` → `RPT_Manufacture_YesNo_Chart`
- `DataSet Test Avail`, `DataSet3`, `New_DataSet_AVL2` → `RPT_Products_Avilabilty_Chart`
- `DataSet2`, `DataSet244`, `Test_DataSet1_Publisher` → `RPT_Product_YesNo_Chart`
- `Test_DataSet1` → `BE_CalculationMethods_SelectAll`
- `DashBoard_Products_Total_Share(_1)` and `Dashboard_Manufacturer_Abuse_Shelf(_1)` → SPs that are **not** in the schema export

None of the 66 RDLs references these shared datasets. They look like leftovers from a dashboard prototype.

**Reports referenced by code but absent from the project:**
- `rpt_ManuSurv_YesNo_M`, `rpt_ManuSurv_NumVal_M`, `rpt_ManuSurv_Cool_MultiVal_M`, `rpt_ProdSurv_YesNo_M`, `rpt_ProdSurv_TotAvailable_M`, `rpt_ProdSurv_TotFaces_M`, `rpt_Visit_Sample` (reporting site)
- every `reportTemplateKey` stored in the `reportTemplates` table; this data is not in the repo (Q3)

---

## 4. Client portal screen inventory

| Screen | URL | Roles | Inputs | Outputs / actions | Main SPs |
|---|---|---|---|---|---|
| Login | `~/Account/Login.aspx` | anon | user/password | Persistent sign-in → dashboard | BE_CustomerUser_SelectbyUserId |
| Overview (dashboard) | `~/ClientSite/dashboard.aspx` | Admins, Client | report type, city (-111 / -99 / id), category, serve, doors, calc, date from/to | Pivot grid (Availability / Coolers / TopShop), Excel export | BE_Campaign_SelectbyuserId, BE_city_SelectByCampaignUser, BE_Category_SelectByCampaignUser, BE_Choices_SelectbyChoiceListId, BE_Questions_SelectByReportId, CWS_* pivots |
| Ready-Made | `~/ClientSite/ReadyMade.aspx` | Admins, Client | deal | Completed-execution cards with counters → ExecutionOverview | BE_Deal_SelectAll / BE_Deal_SelectByUserId, BE_Execution_SelectAll / BE_Execution_SelectbyUserId, BE_Counters_* |
| Execution Overview | `~/ClientSite/ExecutionOverview.aspx?executionId=` | Admins, Client | as dashboard, campaign-scoped | Pivots, tabs, zip download of all outputs | BE_City_SelectByCampaign, BE_Category_SelectByCampaignId, BE_StartEnd_GetByExecutionId_* |
| Execution Details | `~/ClientSite/ExecutionDetails.aspx?executionId=&op=` | Admins, Client | city / region / district, chain, outlet type, report, category, industry, segment, serve | Generated-report instance list, PDF.js preview, zip of selected | BE_Chain_SelectbyExecution, BE_OutletType_SelectbyExecution, BE_Reports_SelectbyExecutionId, BE_ExecutionReportInstances_Search, BE_ExecutionReportInstances_getHeaderData |
| Customized: Producers | `~/ClientSite/CustomizedReports/Manufacturers*.aspx` | Admins, Client | deal → campaign → report → answer / calc, producers, geography, chain, type, outlet, date mode, display type, grouped by | ReportViewer (SSRS) | BE_Deal_SelectByCustomerId, RPT_Campaigns_SelectAll, BE_Reports_SelectbyCampaignId, RPT_LK_*, RPT_LKP_ReportTemplate |
| Customized: Brands | `.../Brands*.aspx` | Admins, Client | + manufacturer → brands | ReportViewer | + BE_CampaignsBrands_SelectbyCampaignIdManufacturerId, RPT_LKP_Brands_GetByIds |
| Customized: Products | `.../Products*.aspx` | Admins, Client | + manufacturer → brand → products, category, serve | ReportViewer | + BE_CampaignsProducts_SelectbyCampaignIdBrandId, RPT_Categories_ByProductIds, RPT_PackUses_ByProductIds, BE_ReportParameterValue_*, RPT_LKP_Products_GetByIds |
| Visits Log | `.../VisitsLog.aspx` | Admins (menu); Client by URL | deal, campaign, geography, chain, type, outlet, dates | SSRS VisitLog | RPT_Deals_SelectAll, RPT_Campaigns_SelectAll |
| Surveyors Follow-Up | `.../FollowUp.aspx` | Admins (menu); Client by URL | deal, campaign, schedules, employee | SSRS Followup | RPT_Employees_SelectByCampaign, RPT_LK_Schedule_SelectAll |

---

## 5. Stored procedures and views used (1–3 lines each)

### 5.1 Portal, dashboard and execution SPs
- **BE_CustomerUser_SelectbyUserId(@customerUserId varchar(128))**: customerUsers ⋈ customers ⋈ AspNetUsers where `userSecId = @param`. Returns customerUserId, customerId, customerName, isActive.
- **BE_Campaign_SelectbyuserId(@userId bigint)**: campaigns of the customer of `customerUserId = @userId`, ordered by id DESC.
- **BE_Deal_SelectByUserId / BE_Execution_SelectbyUserId**: deals and executions of a customer user. **The parameter has length 1** (D-02).
- **BE_Deal_SelectByCustomerId(@customerId bigint)**: deals of the customer, ordered by id DESC. **BE_Deal_SelectAll / BE_Execution_SelectAll**: unscoped.
- **BE_city_SelectByCampaignUser / BE_Category_SelectByCampaignUser**: distinct cities or categories for the campaign and/or user; NULL = no filter.
- **BE_Questions_SelectByReportId(@reportId)**: the report's questions ordered by `questionOrder`. `ISNULL(int,'')` yields 0.
- **BE_Choices_SelectbyChoiceListId(@id)**: choices ordered by `choiceOrder`.
- **CWS_Products_Avilabilty_Pivot**: dashboard availability % per location (-111 / -99 / city) and product (RPT-031). The TotalShelfs subquery has no status filter.
- **CWS_Manufacturer_Coolers_Pivot**: outlets with an N-door cooler per manufacturer. Question 53 is hardcoded; end sentinel typo `'09-09/1900'`.
- **CWS_Manufacturer_YesNo_Pivot / CWS_Manufacturer_NumVal_Pivot**: TopShop % or count per manufacturer and location. NumVal compares `@campaignIds = -99` as an int.
- **v_ExecutionDetails** (view): execution window by intervalTypeId (RPT-046).
- **BE_Counters_ExecutionLocations / BE_Counters_ExecutionOutlets**: distinct geography and outlets with completed visits in the window.
- **BE_StartEnd_GetByExecutionId_Periods / _Schedules**: default date bounds for ExecutionOverview.
- **BE_City_SelectByCampaign → BE_CampaignsDistricts_SelectCities, BE_Category_SelectByCampaignId**: campaign-scoped lookups.
- **BE_CampaignsDistricts_SelectCities_CompleteVisits / _SelectRegionsByCityId_CompleteVisits**: geography with completed visits between start and end.
- **BE_Chain_SelectbyExecution / BE_OutletType_SelectbyExecution**: chains and types of outlets with completed visits in the execution window.
- **BE_Industry_SelectByCampaignId**: industries via campaignsProducts → products → brands → segments.
- **BE_Reports_SelectbyExecutionId / BE_Reports_SelectbyCampaignId**: reports of a survey type that appear in the campaign's reportSets.
- **BE_ExecutionReportInstances_Search**: PDF report instances (`exportFormatId = 1`) for an execution, filtered by parameterIds 22, 24, 25 and 51.
- **BE_ExecutionReportInstances_getHeaderData**: header labels from hardcoded parameterIds (RPT-060).
- **BE_ReportRunningParameters**: parameter lookup used by the search.

### 5.2 Customized-report lookup SPs
- **RPT_Campaigns_SelectAll(@dealId)**: active campaigns of the deal. **RPT_Deals_SelectAll**: all deals, including inactive.
- **RPT_LK_QuestionType_SelectByReportId**: returns reportTypeId aliased as questionId. **RPT_LK_ReportType_SelectByReportId**: returns the report's questions. The names are swapped.
- **RPT_LK_CalculationMethods_SelectAll(@questionTypeId)**: methods only for types 1 and 2; no result set otherwise. **BE_CalculationMethods_SelectAll**: all methods.
- **RPT_LK_ReportsChoices_SelectAll(@reportId)**: choices of the report's question lists, when `hasAnswerChoices = 1`.
- **RPT_LK_Schedule_SelectAll(@campaignId)**: active schedules with campaign visits; labels in AR and EN. **RPT_LK_Schedule_NameEN_ById**: schedule label.
- **RPT_LKP_Periods_SelectByCampaignId / RPT_LKP_Periods_SelectByperiodId**: active periods (published or not).
- **RPT_LK_Cities_SelectAll / RPT_LK_Regions_SelectAll / RPT_LK_Districts_SelectAll / RPT_LK_Outlets_SelectAll**: active geography for the campaign, and outlets by geography. Districts has a precedence bug; Outlets returns the Arabic name as EN.
- **RPT_LK_chains_SelectAll, RPT_LK_OutletTypes_SelectAll**, and the `*_GetById` / `*_NameEN_ById` helpers: names for headers.
- **RPT_LKP_ReportTemplate(@reportId, @presentationFormId, @surveyId)**: reportTemplateKey (the SSRS report name).
- **BE_CampaignsManufacturers_SelectbyCampaignId, BE_CampaignsBrands_SelectbyCampaignIdManufacturerId, BE_CampaignsProducts_SelectbyCampaignIdBrandId**: campaign entity trees by survey type (RPT-084 .. RPT-086).
- **RPT_Categories_ByProductIds, RPT_PackUses_ByProductIds, BE_ReportParameterValue_GetClassification, BE_ReportParameterValue_GetSegment**: return the single shared value, or -99 when the selected products span more than one value.
- **RPT_LKP_Brands_GetByIds, RPT_LKP_Products_GetByIds, RPT_Manufacturers_GetByIds**: header names by headerGroupedBy.
- **RPT_Employees_SelectByCampaign**: active employees with visits in the campaign.

### 5.3 SSRS report SPs
- **Manufacturer**
  - **RPT_Manufacture_MultipleChoice_Chart / _Detail**: type-1 answers per visit. OutletCount = COUNT of completed visits in the schedule for `campaignsVisits.campaignId = @campaignId` (0 when -99). Detail has no status filter, and its OutletCount is all-time.
  - **RPT_Manufacture_YesNo_Chart / _Detail**: type-2 answers matching @answer. A degenerate campaignsManufacturers join causes a cross join; `'09-09/1900'` typo.
  - **RPT_Manufacturer_Avilabilty_Chart / _Detail**: warm/cold shelf per visit (default `لا`). The Chart file has **mojibake** Arabic literals.
  - **RPT_Manufacturer_Cooler_Count_Chart**: has-cooler flag per outlet and schedule; no status filter.
  - **RPT_Manufacturer_NumVal_Chart / _Detail**: raw type 3/4 answers; no status filter; `GROUP BY CONVERT(int, answer)`.
  - **RPT_Manufacturer_Percent_Chart / _Detail**: q1 answer and the q2 SUM per visit; `@answer` unused.
  - **RPT_Manufacturer_Sum_Chart / _Detail**: `SUM(int answer)` over a question list; no status filter.
- **Brand**
  - **RPT_Brand_MultipleChoice_Chart, RPT_Brands_MultipleChoice_Detail**: `@manufacturerId` unused; OutletCount scope depends on the date mode.
  - **RPT_Brand_YesNo_Chart, RPT_brand_YesNo_Detail**: OutletCount = COUNT DISTINCT completed visits with a survey for the brand and question. The inner chain and date predicates wrongly reference the outer query.
  - **RPT_Brands_Numval_Chart / RPT_Brands_NumVal_Detail**: raw answers; strict campaign; no status filter.
  - **RPT_Brands_Percent_Chart / _Detail**: answer1 = SUM of q2, Answer2 = SUM of q1; strict campaign.
  - **RPT_Brands_Shares_Chart / _Details**: TotalBrandsViews, TotalManufacturersViews, TotalSegments (whole visit, restricted by the brand list).
  - **RPT_Brands_Sum_Chart / _Detail**: `SUM(int)`. The Chart filters types 3 and 4; the Detail does not.
  - **RPT_Brands_Total_Shares_Chart / _Detail**: warm/cold totals for brand, manufacturer and segment, `ISNULL(..., 0)`.
- **Product**
  - **RPT_Product_MultipleChoice_Chart / _Detail**: COUNT of answers per product and schedule. Chart OutletCount = COUNT of visit rows; Detail OutletCount is uncorrelated (a constant).
  - **RPT_Product_NumVal_Chart / _Detail, RPT_Product_Sum_Chart / _Detail**: raw or summed numeric answers.
  - **RPT_Product_Percent_Chart / _Detail**: q2 sum and q1 sum per visit. The Detail lacks -88/-77, requires a schedule range, and has the date typo.
  - **RPT_Product_Price_Chart / _Details**: raw price answers. The Chart appends `' EGP'`.
  - **RPT_Product_Shares_Chart / _Detail**: Products / Brands / Manufacturers / Segments views. Strict campaign; **no status filter**.
  - **RPT_Product_Shelf_Share_All_Chart / _Table**: old-style SP; questions 42 and 46 hardcoded; 8 warm/cold totals; segment-scoped denominator; no status or campaign filter.
  - **RPT_Product_YesNo_Chart / _Detail**: filters in HAVING. OutletCount = COUNT DISTINCT completed visits with the product and question; chain, date and campaign are not applied to it.
  - **RPT_Products_Avilabilty_Chart / _Detail**: availability (RPT-108). The Detail lacks the question filter, so products can be falsely shown as unavailable.
  - **RPT_Products_MustHave_Chart / _Detail**: must-have % and bucket (RPT-109). The Detail is the availability detail with `@answer` unused.
  - **RPT_Products_ShelfFaces_All_Chart**: Q1 and Q2 faces per visit and product. `@campaignId` unused; no status filter.
  - **RPT_Products_Total_Share_Chart / _Details**: identical bodies; warm/cold totals. No status or campaign filter; `@answer` unused.
- **Visit log and follow-up**
  - **RPT_VisitLog_Detail**: completed visits with employee, geography, outlet, chain and type. No Arabic region fallback.
  - **RPT_VistLog_Manufacturer_Detail / _Brands_Detail / _products_Detail / _Manufacture_Cooler_Detail**: the answers for a single visit (the cooler variant uses `isCoolerAnswer = 1` and `coolerEntityNo`).
  - **RPT_Employees_Followup**: done vs not-done visits per employee and schedule; campaign param ignored.
- **Helpers and missing SPs**
  - **FN:rpt_FnSplit(@List nvarchar(MAX))**: comma split → `(Id, Value nvarchar(10))`, trimmed.
  - **Missing from the schema export:** RPT_CompetitveBrand_Shelf_All, RPT_Manufacturer_Cooler_Count_Detail, DashBoard_Products_Total_Share, Dashboard_Manufacture_MultipleChoice_Chart, Dashboard_Manufacturer_Abuse_Shelf.

### 5.4 Reporting-site-only SPs
SelectAllOutletsTypes, SelectAllChains, RPT_GetOutletByForegin, RPT_GetEmployeesDropDown, RPT_VisitSchedule_Selector, RPT_Allmanufacturers, RPT_ManufacturersQuestions, RPT_BrandsSelector, RPT_SelectIndustries, RPT_SelectSegments, RPT_MainCategory, RPT_SubCategory, RPT_SelectBrands, RPT_BrandsQuestions, RPT_SelectpackUses, RPT_SelectpackTypes, RPT_SelectPackSize, RPT_SelectProductQuestions, RPT_GetReportType_Questions and RPT_GetAllBrandManufactureNames are Arabic dropdown sources. The outlet import uses RPT_Chains_GetByChainName, RPT_OutletTypes_GetByTypeName, RPT_Districts_GetByDistrictName, RPT_Outlets_Check_ByOutletNameDistrictId and RPT_Outlet_Insert_Batch. Many tagged `ssrs` in `sp-usage.tsv` (rpt_CoolerMultiple*, rpt_ManufactureMultiple*, rpt_ShelvesPercentage*, RPT_Log_*, RPT_ProductsSurvey_Warm/Cold, RPTMunfuctureChart/Table, rpt_Get*Name) are used only by RDLs that are not in this project (the old `*_M` reports).

---

## 6. Defects and security issues not to carry over

| ID | Issue | Source | Rewrite action |
|---|---|---|---|
| D-01 | **IDOR:** `ExecutionOverview` and `ExecutionDetails` accept `executionId` from the query string with no ownership check. Any Client can view and download any customer's report outputs. | `CS/Execution*.aspx.cs` | Authorize the execution through its campaign → deal → customer |
| D-02 | `BE_Deal_SelectByUserId` (`varchar`) and `BE_Execution_SelectbyUserId` (`nvarchar`) declare their parameter with no length (length 1). Only the first character of customerUserId is compared, so data leaks across customers or is missed. | SPs | Use typed bigint and scope by customerId |
| D-03 | The campaign id list is built as `"0"` + `"id,"`. This gives a leading zero and a trailing comma, and a user with no campaigns gets `"0"`. | `CS/dashboard.aspx.cs` | Pass a proper id collection |
| D-04 | `CWS_Manufacturer_NumVal_Pivot` compares `@campaignIds = -99` as an int, so a list such as `"012,13,"` raises a conversion error for clients. | SP | Fix |
| D-05 | The campaign, report, product and SSRS parameter ids are not validated against the customer on the server. Only the deal list is scoped. A client can tamper with ids or call SSRS directly. | `CS/DataService.cs`, `WebService.asmx` | Enforce server-side scoping on every query and report call |
| D-06 | `WebService.asmx` `BindCampaigns` and `BindExecutions`, and the reporting-site `Bindcampaigns`, return **all** records, unscoped. | `CS/WebService.asmx.cs`, `RS/DataService.cs` | Remove or scope |
| D-07 | Visits Log and Follow-Up are admin-only only through JS menu hiding, and their deal lists are unscoped. | `CS/Client.master`, pages | Enforce role server-side |
| D-08 | The reporting site has `authentication mode="None"` and its `/Reports` authorization is commented out, so it is anonymous. The outlet import (a write operation) is reachable as well. | `RS/Web.config`, `RS/Reports/Web.config` | Do not carry over; put behind auth |
| D-09 | **Plaintext credentials:** `REPORT_SERVER_USER` / `REPORT_SERVER_PASSWORD` (`<redacted>`) / `REPORT_SERVER_DOMAIN` sit in the backend `Web.config`, and `NetworkCredential(user, <redacted>, domain)` is hardcoded in `Manufacture_new.aspx.cs` and `products_rpt_new.aspx.cs`. | config, code | Use a secret store; rotate |
| D-10 | Report server URLs are hardcoded to private IPs (192.168.102.129, 192.168.33.128, 192.168.189.147, 192.168.189.130), to `localhost`, and to `retailsrv.cloudapp.net`. | `RS/*`, `CS/*` | Configure |
| D-11 | The Brands page ignores outlet and outletType (always -99), forces calc method `"1"`, and blanks the answer unless it is 33 or 34. | `CS/CustomizedReports/Brands*.cs` | Fix |
| D-12 | `CampaignId` is stored in a `static` field in user controls, so it is shared across sessions and concurrent users see each other's campaign. | `CS/CustomizedReports/*.ascx.cs` | Per-request state |
| D-13 | SQL string concatenation (`Select cityName from cities Where cityId='...'`) allows SQL injection. | `RS/Reports/products_rpt_new.aspx.cs` | Parameterize |
| D-14 | Sentinels are inconsistent (-99 vs 0 vs `""` vs `-111`), and synthetic id -6 means "illegal shelf" for manufacturers but "any availability" for products. | many | Use one enum or nullable |
| D-15 | District filters are lost: Visits Log never sets districtId; ExecutionDetails passes district = NULL; the district cascade's category collides with `"Region"`. | `CS/*` | Fix |
| D-16 | `RPT_LK_Districts_SelectAll` ignores the city when region = -99 (operator precedence). | SP | Fix |
| D-17 | The end-date sentinel typo `'09-09/1900'` appears in `CWS_Manufacturer_Coolers_Pivot`, 8 manufacturer SPs (YesNo, NumVal, Percent, Sum Chart/Detail), Product Percent_Detail, Shares, ShelfFaces and Total_Share. It risks a conversion error or no sentinel match. | SPs | Use nullable dates |
| D-18 | `reportInstances / exportFormatCount` divides by zero. The zip download uses ContentType `application/pdf`. Exceptions are swallowed. | `CS/ReadyMade.aspx.cs`, `CS/ExecutionOverview.aspx.cs` | Fix |
| D-19 | Uploaded Excel files are saved under the client-supplied filename into a web folder (`~/Excel`), allowing path and overwrite abuse. Generated outputs also live under the web root `/ReportOutput`. | `RS/outletimport.aspx.cs` | Store safely |
| D-20 | The completed-visit filter (`statusId = 3`) is missing in:<br>• Manufacturer MC_Detail, Cooler_Count, NumVal, Sum<br>• Brand MC, NumVal, Percent, Shares, Total_Shares, Sum<br>• Product Shares, Shelf_Share_All, ShelfFaces, Total_Share<br>• the TotalShelfs subquery of `CWS_Products_Avilabilty_Pivot` | SPs | Apply consistently |
| D-21 | OutletCount has more than 6 different definitions. Some count visit rows instead of distinct outlets; some subqueries are uncorrelated or reference outer aliases; some ignore campaign, date or chain. | SPs | One canonical denominator |
| D-22 | Campaign scoping goes through the entity link table (campaignsProducts, campaignsManufacturers, campaignsBrands), not `campaignsVisits`. With `campaignId = -99`, rows are duplicated per campaign and sums are inflated. The YesNo and Availability SPs also cross-join campaignsManufacturers. | SPs | Scope by visit campaign |
| D-23 | With `@brandId` / `@productId = '-99'`, the Shares, Total_Share and MustHave SPs return NULL or 0 denominators and 0%. | SPs | Handle "all" |
| D-24 | Answers stored as strings are converted with `CONVERT(int, ...)`, which fails on decimals. Scalar answer subqueries fail when a visit has duplicate answers. | SPs | Typed numeric answers |
| D-25 | `CAST(x AS nvarchar)` truncates names to 30 characters; several fallbacks point at the wrong column; `RPT_Manufacturer_Avilabilty_Chart` contains mojibake Arabic literals. | SPs | Fix |
| D-26 | The reporting VisitsLog end date excludes the final day (no +1 day), and reporting ManufacturersSurvey passes the raw date text. This differs from the client versions. | `RS/Reports/*` | Standardize |
| D-27 | `RPT_Employees_Followup` ignores `@campaignId`, so counts span all campaigns. | SP | Fix |
| D-28 | `RPT_LKP_ReportTemplate` ignores `reportTemplates.isActive` / `isDefault`, and the code takes the first row. | SP, `CS/*` | Filter on both |
| D-29 | The reporting-site login crashes for customer users (`Rows[0]` on an empty table). | `RS/Account/Login.aspx.cs` | n/a |
| D-30 | Legacy RDLs are still in the project: 4 `--`-prefixed reports, 3 `Brands_NumVal_Chart - Backup*` copies, `Products_Price_Details` (a duplicate), and 18 orphan `.rsd` shared datasets. Some RDLs reference SPs missing from the schema. | `RR/` | Do not migrate as-is |

---

## 7. Open questions

1. **Canonical denominator:** availability, YesNo and MultiVal percentages should divide by which of these: distinct outlets visited, distinct completed visits, or visits that surveyed that entity and question? Legacy has more than 6 variants (D-21), and the dashboard uses distinct outlets (RPT-031).
2. **Campaign scoping:** should report data be limited to visits of the selected campaign (campaignsVisits) instead of "entity is in the campaign" (D-22)?
3. **Template keys:** the `reportTemplates` / `reportTemplatesPresentations` seed data (reportTemplateKey ↔ RDL name) is not in the repo. Which of the 66 RDLs are actually deployed and referenced?
4. Are the old Arabic reporting site, its Excel batch rendering (`*_M` reports that are not in the project) and the outlet import still in use? Should the outlet import move to the backend admin?
5. Should Visits Log and Follow-Up be available to Client users, given that they are hidden only by JS?
6. Should period lists exclude unpublished periods (`isPublished = 0`) for clients?
7. For the dashboard, should the hardcoded report ids (89, 23, 26, 33, 35, 36, 39), cooler question 53 and choice list 3 become configuration?
8. Should currency (`EGP`) and the Arabic answer literals (`نعم` / `لا`) be replaced by choice ids and language-neutral flags?
9. When `-111` ("All" aggregated) and `-99` (per city) are both kept, do the new UI labels need to make the difference clear?
10. In the SSRS embedding pattern for the new app, should the server pass parameters (to avoid tampering, D-05) and should a service account replace the plaintext credentials (D-09)?
11. Must-have: should visits with 0% (no listed product present) be counted, since legacy excludes them? And how should a ratio between 0.999 and 1 be bucketed (legacy returns `''`)?
