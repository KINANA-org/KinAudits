# Retail Audit: new platform architecture

This replaces the legacy system, which had five components:

- ASP.NET Web Forms on .NET 4.5;
- ASMX services;
- a Titanium Alloy mobile app;
- SQL Server stored procedures;
- SSRS reports.

The business rules are catalogued in `docs/business-rules/` (rule IDs MOB-, MD-, PLN-, RPT-), and the code cites those IDs wherever it implements a rule.

```
src/backend   .NET 10 – ASP.NET Core Web API + EF Core 10 (IIS in-process)
  KinAudits.Domain          scaffolded entities (database-first) + Identity types
  KinAudits.Application     business modules (FieldSurvey, MasterData, Dashboard, Auth contracts)
  KinAudits.Infrastructure  EF Core DbContext, Identity, JWT, Bold Reports renderer + the 66 RDL reports
  KinAudits.Api             controllers, auth policies, Serilog, serves the Angular build (wwwroot)
src/web       Angular 21 + Angular Material 3 (Arabic RTL / English, dark mode) → builds into Api/wwwroot
src/mobile    Flutter surveyor app (offline queue, JWT, Material 3, Arabic RTL)
database      legacy schema (sqlpackage export) + additive migrations
tests         xUnit: legacy-parity and integration tests against a restored sandbox DB
```

## Principles

- **Same database, additive changes only.** The new API runs on the existing schema, so the legacy apps can keep running in parallel during cut-over. Every change is an idempotent script in `database/migrations`.
- **Business logic moves from stored procedures into C#.** Read paths are checked against the legacy procedures with golden-master tests (`FieldSurveyParityTests` compares 40 real visits, which is 25,160 survey questions, and they are identical).
- **Keep the intent, drop the defects.** Each catalogue has a "defects – do NOT carry over" section. Where the code deliberately differs from legacy behaviour, a comment says `fix` and gives the rule ID.
- **Multi-statement writes run in one transaction.** The legacy procedures used none.

## Identity compatibility (legacy ASP.NET Identity 2 tables)

`database/migrations/001_identity_core_compat.sql` adds what ASP.NET Core Identity needs, without breaking Identity 2:

- `NormalizedUserName`, `NormalizedEmail` and `NormalizedName` are **persisted computed columns** (`UPPER(...)`), so the legacy app never has to maintain them.
- `ConcurrencyStamp`, `AspNetRoleClaims` and `AspNetUserTokens` are added.
- `LockoutEnd` is mapped to the legacy `LockoutEndDateUtc` column through a value converter.
- `refreshTokens` holds rotating refresh tokens, stored as SHA-256 hashes. If a used token is replayed, the whole token family is revoked.
- `surveySubmissions` provides an idempotency key for each mobile submission.
- **Password hashes:** new hashes are Identity V3. Existing legacy V2 hashes still verify and are upgraded to V3 on each user's next login, so no password reset is needed. The legacy site is not supported side by side.

Tokens:

- **Access token:** JWT, 30 minutes.
- **Refresh token:** 7 days on the web, 30 days on mobile.
- **Web:** the access token is kept in memory and the refresh token in localStorage.
- **Mobile:** the refresh token is kept in secure storage.

## Modules: status

| Module | Legacy | Status |
|---|---|---|
| Auth (web + mobile, version gate MOB-024) | Login.aspx, MobileService.Login | done |
| Field survey API (`/api/mobile`) | MobileService.asmx | done, parity-tested |
| Flutter surveyor app | Titanium Alloy app | builds and runs on the Android emulator (`src/mobile/README.md`); sign-in reaches the API |
| Master data (20 entities incl. deals and monthly schedules, metadata-driven) | /Admin/* list/add/update pages | done, integration-tested |
| Dashboard | (new) | done |
| Employees / customer users (`/api/users`, Admins only) | Admin/Employee, Admin/CustomerUser | done; full lifecycle integration-tested through the real Identity stack |
| Questions / choice lists / survey links (`/api/surveys`) | Admin/Questions, ChoiceList | done, integration-tested (MD-240..261; the unlinked MD-262..264 pages are not ported) |
| Planning: campaign wizard, visit planning, visit review (`/api/planning`) | AddCampaign, Visits, VisitReview | done; review parity-tested against BE_Visit_Review, wizard + assignment integration-tested |
| Execution definitions + report definitions (`/api/planning/executions`, `/api/planning/reports`) | Admin/Execution/*, Admin/Reports/* | done, parity-tested against the BE_Execution_* / BE_Reports_* procedures ([sp-conversion-wave-1.md](sp-conversion-wave-1.md)); Angular screens done (`/planning/executions`, `/planning/report-config`; run and download buttons stay disabled until the execution run is ported) |
| Execution run (report instances, parameters, report render, zip) | PreviewExecution.aspx | to do (later wave: background job, PLN-140..166) |
| Excel outlet import (`/api/planning/outlet-import`) | Excel/outletimport.aspx | done, integration-tested (MD-174/175) |
| Client portal: overview pivots, Excel export, ready-made executions (`/api/client`) | ClientSite/dashboard, ReadyMade, ExecutionOverview | done, scoped to the user's customer on the server (D-01, D-02, D-05); Angular screens done (`/client`, `/client/executions`, `/client/executions/:id`); admins open them under the Client portal menu |
| Back-office reports: surveyors follow-up, visits log Excel export (`/api/reports`) | CustomizedReports/FollowUp, VisitsLog (Followup.rdl, VisitLog.rdl) | done without SSRS; back office only (D-07); follow-up applies the campaign filter (D-27) and compares months, not schedule ids; the visits log export holds the newest 500 completed visits; Angular screen `/reports` |
| Customized survey charts + execution report files (ExecutionDetails preview/zip) | CustomizedReports/Manufacturers, Brands, Products; ExecutionDetails | to do (04 catalogue): the reports themselves run in Bold Reports (see [Reports](#reports-bold-reports)); the execution preview/zip still needs the execution run |
| Legacy RDL reports in Bold Reports: viewer (`/reports/viewer`, `/api/report-viewer`) and file render (`POST /api/reports/render`) | RetailReports/*.rdl on SSRS (`/RetailAuditReports/<name>`) | done; all 66 RDL files converted, 60 render against the sandbox and 6 fail on legacy database defects exactly as before (see `BoldReportsTests`); back office only |
| Survey charts in Angular (pilot): manufacturer yes/no chart, `/reports/charts/manufacturer-yes-no`, `/api/reports/charts` | Manufacturers_YesNo_Chart.rdl (`rpt_Manufacture_YesNo_Chart`) | pilot done; parity-tested against the procedure (`SurveyChartsParityTests`); the other survey charts still run in Bold Reports (see [Survey charts in Angular](#survey-charts-in-angular-syncfusion-pilot)) |

### Master-data engine

`MasterEntity<T>` (in `KinAudits.Application/MasterData`) implements the rules that apply to every legacy admin page (MD-003..020):

- search on the Arabic and English names;
- status filter: all, active or inactive;
- freeze/activate with no cascade to children;
- hard delete, blocked when the row is referenced;
- trimmed names;
- duplicate-name checks.

`MasterDefinitions` declares each entity: its fields, cascades, uniqueness scope and **hooks** for the entity-specific rules:

- product names are generated (MD-112), and the affected products are regenerated when a brand, category, pack, pack type or unit changes;
- questions are linked automatically when a manufacturer, brand or product is created (MD-092/102/124);
- `roundedSize` is computed for packs (MD-141);
- a new outlet inherits its outlet type's segments (MD-167).

The Angular `MasterList`/`MasterForm` screens are generated from `GET /api/master/meta`, so adding an entity is a backend-only change.

## Re-scaffolding entities after a schema change

```powershell
cd src/backend
dotnet build KinAudits.Infrastructure
dotnet ef dbcontext scaffold "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true" Microsoft.EntityFrameworkCore.SqlServer `
  --project KinAudits.Infrastructure --startup-project KinAudits.Infrastructure `
  --context KinAuditsDbContext --context-dir Persistence --output-dir ../KinAudits.Domain/Entities `
  --namespace KinAudits.Domain.Entities --context-namespace KinAudits.Infrastructure.Persistence `
  --no-onconfiguring --no-build --force  <all tables except AspNet* and __MigrationHistory via --table>
```

Then re-apply these edits to the generated `KinAuditsDbContext.cs`:

1. Change the base class to `IdentityDbContext<ApplicationUser, ApplicationRole, string>`.
2. Add the usings `KinAudits.Domain.Identity` and `Microsoft.AspNetCore.Identity.EntityFrameworkCore`.

All custom mapping lives in `KinAuditsDbContext.Identity.cs`, so it survives re-scaffolding.

## Hosting on IIS

1. Install the **.NET 10 Hosting Bundle** on the server.
2. Build the web app: `cd src/web; npm ci; npx ng build`. The output goes to `KinAudits.Api/wwwroot`.
3. Publish the API: `dotnet publish src/backend/KinAudits.Api -c Release -o <site folder>`.
4. Create the IIS site with **No Managed Code** for the app pool. `web.config` is already set up for in-process hosting and includes security headers.
5. Put secrets in `appsettings.Production.json` on the server (git-ignored) or in environment variables, never in the repo:
   - `ConnectionStrings:RetailAudit`
   - `Jwt:SigningKey` (≥ 32 characters, random)
   - `BoldReports:LicenseKey` (environment variable `BoldReports__LicenseKey`); the legacy SSRS server is no longer needed, and its Administrator password must still be rotated
   - `Syncfusion:LicenseKey` (environment variable `Syncfusion__LicenseKey`) for the Angular survey charts
6. Grant the app pool identity write access to `logs/`. Serilog writes daily rolling files and keeps 30 days.
7. `GET /health` checks the database connection.
8. Chart exports need Chromium on the server; see [Reports](#reports-bold-reports).

## Reports (Bold Reports)

The 66 legacy SSRS reports (`RetailReports/*.rdl`) run in-process with Bold Reports (`BoldReports.Net.Core`); there is no report server.

- **Files:** `KinAudits.Infrastructure/Reporting/Reports/*.rdl`, copied to the output folder. They were converted by `tools/convert-rdl-to-bold.py`, which replaces the shared `RetailAuditDb` data source with an embedded one holding a placeholder connection string; the API swaps in `ConnectionStrings:RetailAudit` when it loads a report or subreport. Re-run the script if the legacy RDL files change. The three `Brands_NumVal_Chart - Backup*` copies are git-ignored and used by no template.
- **Viewer:** `/reports/viewer` (back office). It lists the reports, takes `?report=<name>` and pre-fills parameters with `p.<name>=<value>` (repeat for multi-value). The viewer sends the JWT in a `serviceAuthorizationToken` header; `GetResource` and `PostFormReportAction` are anonymous because the viewer cannot add headers there (they serve only cached viewer assets and export form posts).
- **Files without the viewer:** `POST /api/reports/render` with `{ "report": "Followup", "format": "pdf|excel|word|powerpoint|csv|html", "parameters": [{ "name": "employeeId", "value": "-99" }] }`.
- **License:** without `BoldReports:LicenseKey` the engine reports an unlicensed notice and output may carry a watermark. Put the key in user secrets (`dotnet user-secrets set BoldReports:LicenseKey <key> --project src/backend/KinAudits.Api`) or the environment variable `BoldReports__LicenseKey`; never in `appsettings.json`. Online validation calls Bold's licensing service; set `BoldReports:OfflineLicenseValidation` for an offline key.
- **Charts in exports (PDF, Word, HTML, PowerPoint):** Bold draws charts in a headless browser. The API uses Playwright Chromium: install it once on the server with `pwsh bin/playwright.ps1 install chromium` from the build output (it installs to `%LOCALAPPDATA%\ms-playwright` of the account that runs it, so run it as the app pool identity or set `PLAYWRIGHT_BROWSERS_PATH` for both), or point `BoldReports:ChartExport:BrowserExecutablePath` at an installed Chrome or Edge. The chart page loads Bold's scripts from `cdn.boldreports.com` and jQuery from `cdnjs.cloudflare.com` (`BoldReports:ChartExport:Scripts` / `DependentScripts`), so the server needs that outbound access or self-hosted copies. With `BoldReports:ChartExport:Enabled=false` exports leave charts out.
- **Tests:** `BoldReportsTests` checks the catalogue, the data-source conversion, every DB template key and the Visit Log subreports, and renders every report to PDF against `RetailAudit_Legacy` (about 3 minutes).

## Survey charts in Angular (Syncfusion pilot)

The manufacturer yes/no chart is rebuilt as an Angular screen to try replacing the RDL charts with app screens: the API computes the numbers in C# and Syncfusion Essential JS 2 (charts and grid, Material 3 theme) draws them in the app's font, colours, dark mode and Arabic layout.

- **Numbers:** `SurveyChartsService` (`/api/reports/charts`). Per month, the denominator is the campaign's completed visits (legacy `OutletCount`; the canonical denominator is still open, Q1) and the numerator is the visits whose answer for the manufacturer's question matched (RPT-114). Only questions set up for the campaign's manufacturers count, campaign scoping applies to both numbers (fix D-22) and months are compared, not schedule ids (RPT-146). `SurveyChartsParityTests` compares the cells, monthly visit counts and manufacturers with `rpt_Manufacture_YesNo_Chart`.
- **Deliberate differences from the RDL:** totals add up every month in the range (the old per-manufacturer table showed one month's visit count); the screen has no period, free-date or single-outlet filters yet; the manufacturer filter lists only the manufacturers answered for the chosen question. "Open the old report" opens the Bold report with the same filters for comparison during the pilot.
- **Screen:** `features/reports/charts/manufacturer-yes-no.ts`. Bars by manufacturer with one bar per month (the range total when there are more than four months), or a trend line per manufacturer (the top eight); % of visits or counts; a grid with Excel export; chart download as PNG or SVG. Colours come from a validated categorical palette with separate light and dark steps, and each manufacturer keeps its slot when the filters change.
- **Styles:** the Syncfusion CSS is the lazy `syncfusion` bundle (`angular.json`, `src/syncfusion-theme.scss`), loaded only by these screens. `LanguageService` puts `e-dark-mode` on `<html>` with the app's `dark` class.
- **License:** the screen fetches `GET /api/reports/charts/license` and registers `Syncfusion:LicenseKey`. Without a key Syncfusion shows a trial banner over the top of the app. Put the key in user secrets (`dotnet user-secrets set Syncfusion:LicenseKey <key> --project src/backend/KinAudits.Api`) or `Syncfusion__LicenseKey`; never in `appsettings.json`. The free community licence covers companies under USD 1M revenue with up to five developers.

## Mobile

- `Mobile:RequiredAppVersion` must equal the app's `APP_VERSION`.
- The legacy Titanium app is not supported; any other version is refused with MOB-VERSION and told to update.
- Finished visits are written to `VISITS_RESULTS/` on the device before they are sent. They are resent automatically, and the server de-duplicates them on `submissionId`.

## Local development

- **Database:** restore the legacy backup as `RetailAudit_Legacy` on local SQL Server, then run `database/migrations/*.sql`.
- **Local test admin:** `database/dev/seed-dev-admin.sql` (git-ignored) creates `dev.admin` and its employee row on the sandbox only. Run it with `sqlcmd -I` (quoted identifiers on).
- **API:** `dotnet run --project src/backend/KinAudits.Api -- --urls http://localhost:5080 --environment Development`. Scalar is at `/scalar`.
- **Web with hot reload:** `cd src/web; npm start`. It runs on port 4200 and proxies `/api` to 5080.
- **Tests:** `dotnet test tests/KinAudits.Tests`. They need the sandbox database; set `RETAILAUDIT_TEST_DB` to override the connection string.

## Planning: deliberate changes from the legacy behaviour

These follow the "do not carry over" list in `docs/business-rules/03-planning-campaigns-executions.md` §6.

| Rule | Legacy | Now |
|---|---|---|
| D-01 | Deal names unique per customer on insert, globally on update | Unique per customer in both cases |
| D-04 | Scope, report-set and assignment saves not transactional; errors swallowed | One transaction per action; errors returned to the user |
| D-05 | Saving a campaign re-activated it and un-published it | Active / published flags are kept |
| D-07 | Period overlap missed a period that encloses another | Any overlap is refused (PLN-072) |
| D-08 | Deleting a period silently deleted its executions | Refused while executions use it |
| D-09 | Mobile question caps allowed MAX + 1 | Count includes the new question; caps come from `Mobile:MaxCoolers/MaxBrands/MaxProducts` |
| D-10 | Past-month checks only in JavaScript, by string comparison | Checked on the server for schedules, assignment and copy |
| D-11 | Copied visits were not linked to any campaign | Copies keep the source visit's campaigns, so they get survey questions on the phone |
| D-12 | Completed visits could be deleted from the review screen | Completed visits are never deleted, moved to another surveyor, or unlinked from a campaign |
| D-13 | Get-or-create of an inactive month returned NULL | Refused with "activate the month first" |
| D-24 | Google Maps with a hard-coded key | Plain OpenStreetMap links for the start and end GPS points |
| D-34 | Inactive reports could be picked for report sets | Only active reports are offered |
| — | A campaign with visits failed to delete with a generic error | Refused up front with a clear message |
| — | English-name columns are `varchar`; an Arabic search term matched names stored as `?` | English columns are only searched when the term fits Latin-1 (`TextSearch`) |

Kept as in the legacy system (open questions in the catalogue, §7): assigning an already-assigned outlet creates another visit frequency (visitFreqNo + 1); campaign names are unique across all deals; report-set answer choices come from the report question with the highest id.

## Employees and customer users: deliberate changes from the legacy behaviour

These follow the "do not carry over" list in `docs/business-rules/02-admin-master-data.md`.

| Rule | Legacy | Now |
|---|---|---|
| D-01 / MD-207 | The employee activate/deactivate toggle flipped `industries.isActive` (wrong SP mapping) | Toggles the employee |
| D-13 / MD-206 | Deleting an employee also deleted the login even when the employee row could not be deleted | Refused when the employee has visits or the login created outlets ("deactivate instead"); otherwise the profile and login are deleted in one transaction |
| D-13 / MD-195 | Deleting a customer user left its login behind | The profile and login are deleted together |
| D-14 / MD-225 | Deactivation blocked new logins only; open sessions stayed valid | Deactivating, removing a role, changing a customer user's customer, or resetting a password revokes refresh tokens; the access token expires within 30 minutes |
| MD-222 | An inactive employee with the Admins role could still sign in to the new portal | Login and session refresh refuse inactive employees, inactive customer users and users of an inactive customer |
| MD-224 | A login with no employee and no customer-user row crashed the login page | Refused with a message |
| D-26 / MD-208/209 | Status "All" was treated as Inactive; an employee appeared once per role | Filters work as labelled; one row per employee |
| D-30 / MD-193 | The page allowed "-" in user names but Identity rejected it; employee mobiles were not validated | One user-name rule (3–15 characters: letters, digits, `.`, `_`, `-`); mobiles are 10–11 digits for both |
| MD-190 | Passwords 6–12 characters with a digit | At least 6 characters with a digit, no spaces; the 12-character maximum is dropped |
| MD-192/203 | Login, roles and profile were created in separate steps (not transactional) | One transaction |
| MD-204 | Every employee update wrote `supervisorId` and `idNo` to NULL | They are kept |
| — | `/Admin` let Operators manage users, including creating Admins | User management is Admins only |
| — | An admin could deactivate or delete their own account or drop their own Admins role | Refused |

Kept as in the legacy system: the Client role is never offered for employees and zero roles is allowed (MD-201); an empty hiring date means today on create and NULL on update (MD-202); user names cannot be changed after creation (MD-194).

## EF Core and database defaults

Many legacy columns have a constant default (`isPublished = 1`, `dependQuestionId = 0`, `isVisitLog = 1`, ...). EF Core leaves a property out of the INSERT when its value equals the CLR default (null, 0, false), and the database default is used instead. Where the legacy procedure always wrote the value, the property is marked `ValueGeneratedNever()` in `KinAuditsDbContext.Identity.cs`, so what the code sets is what gets stored: `outlets.chainId`, `questions.dependQuestionId / isVisitLog / isAppRecord`, `campaigns.isPublished`, `reportSets.isPublished`. Before this, new campaigns were stored as published (PLN-023). Columns no screen writes (for example `deals.autoReporting / isPublished`, PLN-011) keep their database default on purpose. When adding an insert for another table, check its defaults the same way.

## Questions and choice lists: deliberate changes from the legacy behaviour

| Rule | Legacy | Now |
|---|---|---|
| D-22 / MD-257 | Editing a question always wrote `isAppRecord = 0` and `isVisitLog = 0`, so a system question became deletable | The flags are kept; system questions cannot be deleted |
| D-23 / MD-246 | The choices page ignored `isAppRecord`, so system lists could be edited, reordered and emptied | System lists are read-only everywhere |
| D-23 / MD-245 | Move up/down assigned order±1 and could create duplicate orders after deletes | Choices are saved in the order shown and renumbered 1..n |
| MD-256 | Adding surveys to a question relied on try/catch to skip duplicates | Only new links are inserted; the question and all its links are saved in one transaction |

Kept as in the legacy system: at least two choices per list (MD-240); deleting a list used by a question, or a question that has answers or dependants, is refused (MD-248/260); the question type cannot change after creation; linked surveys cannot be unlinked; yes/no questions always use choice list 1; a cooler question needs exactly the manufacturers survey.

## Excel outlet import: deliberate changes from the legacy behaviour

| Rule | Legacy | Now |
|---|---|---|
| D-11 | The upload was saved on the server under its client file name | Processed in memory and never written to disk; .xlsx only, 10 MB, 5,000 rows |
| D-31 / MD-175 | `creationDate` was a 12-hour string without AM/PM | A real timestamp |
| MD-174 | Districts were looked up by name only, although 12 district names exist in two regions | An optional Region column; an ambiguous district without it is rejected and the message names the regions |
| MD-174 | Each row was checked against the database only, then all were batch-inserted, so a row repeated in the file went in twice | The second occurrence is rejected |
| MD-174 | No check on the English name | NameEN must be English text (the column is varchar) |
| — | Upload and insert happened in one step | The file is checked first and nothing is saved; Import then saves all valid rows in one transaction |
| — | (new checks) | Grade must be A–D (default A, as MD-163); ContactEmail format; 255-character limits |

Kept as in the legacy system: the column names, exact Arabic name matching for chain, type and district, the (name, district) duplicate rule, creator = current user, and the issues workbook with the rejected rows.
