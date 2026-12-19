# SP → EF Core conversion, wave 1: execution definitions and report definitions

Scope: the "Executions + report config" module (catalogue `docs/business-rules/03`, §2.8 and §2.11), CRUD and LOOKUP procedures only.
**Left for a later wave:** every REPORT procedure (RPT_*, CWS_*, anything used by SSRS) and the complex execution run (§2.9–2.10).

| Code | Path |
|---|---|
| Execution definitions | `src/backend/KinAudits.Application/Planning/ExecutionService.cs`, `ExecutionContracts.cs` |
| Report definitions | `src/backend/KinAudits.Application/Planning/ReportDefinitionService.cs`, `ReportDefinitionContracts.cs` |
| API | `src/backend/KinAudits.Api/Controllers/ExecutionsController.cs` → `/api/planning/executions`, `/api/planning/reports` (BackOffice policy) |
| Tests | `tests/KinAudits.Tests/ExecutionReportParityTests.cs` |

## 1. Procedures in this wave

| Procedure | Category | Inputs → output | Side effects | Port |
|---|---|---|---|---|
| BE_Execution_Search | LOOKUP | deal?, campaign?, date?, status? → executions + campaign / period / schedule names, `ORDER BY executionEndTime DESC` | none | `ExecutionService.SearchAsync` |
| BE_Execution_SelectbyId, BE_Execution_SelectDetailsById | LOOKUP | id → execution + campaign + status (+ v_ExecutionDetails windows) | none | `GetAsync` (window computed from the same inputs as the view) |
| BE_Execution_Insert / _Update | CRUD | all columns | INSERT / UPDATE | `CreateAsync` / `UpdateAsync` with the page's validation (PLN-120..126) |
| BE_Execution_Delete | LOGIC (trivial) | id | DELETE instances, DELETE execution (no transaction) | `DeleteAsync`: two `ExecuteDelete` in one transaction |
| BE_IntervalType_SelectAll, BE_Execution_SelectAllStatus, BE_periods_SelectAll, BE_Schedule_SelectAll | LOOKUP | – | none | `OptionsAsync` |
| BE_Reports_Search | LOOKUP | survey?, name?, active?, type? → DISTINCT reports + type name, `ORDER BY reportId DESC` | none | `ReportDefinitionService.SearchAsync` |
| BE_Reports_SelectbyId, BE_Questions_SelectByReportId | LOOKUP | id → report + hasAnswerChoices; questions by questionOrder | none | `GetAsync` |
| BE_Questions_SelectAllbySurveyId, BE_ReportType_SelectAll | LOOKUP | – | none | `CandidateQuestionsAsync`, `OptionsAsync` |
| BE_Reports_Insert, BE_ReportsQuestion_Insert, BE_SurveyReports_Insert | CRUD | – | 3 INSERTs from 3 SP calls | `CreateSumAsync` / `CreatePercentageAsync`: one `SaveChanges` |
| BE_Reports_Update, BE_ReportsQuestion_DeletebyReportId + _Insert | CRUD | – | UPDATE, DELETE all links, INSERT | `UpdateSumAsync` / `UpdatePercentageAsync` / `UpdateHeaderAsync` |
| BE_Reports_ActivateDeactivate | CRUD | id, flag | UPDATE | `SetActiveAsync` (`ExecuteUpdate`) |
| BE_Reports_Delete | CRUD | id | DELETE (FK cascade) | `DeleteAsync` (`ExecuteDelete`) |

None of them uses cursors, temp tables, dynamic SQL, window functions, locking hints or an explicit isolation level, so all were converted to LINQ.

## 2. Deferred (later refactor wave)

| Procedures | Why deferred |
|---|---|
| RPT_*, CWS_*, BE_CalculationMethods_SelectAll (anything with `ssrs` usage) | REPORT category. SSRS keeps calling them. Stay in the database (05 §1 keep rule). |
| BE_Execution_UpdateStatus, BE_ExecutionReportInstances_Insert / _InsertPath / _Delete / _SelectAll / _Search / _getHeaderData, BE_ExecutionReportsParameters_*, BE_Parameters_SelectByTemplate, BE_ReportTemplate_SelectByReportInstance, BE_CommaSeparated_*, BE_ReportParameterValue_*, BE_CampaignsDistricts_*_CompleteVisits, BE_ExportFormats_SelectByExecution, BE_ReportInstanceParameters_SelectByReportInstanceId | The execution run (PLN-140..166): instance fan-out, ~40 magic parameter mappings, comma lists, SSRS rendering, files, zip, status machine. It needs a background-job design (D-16/D-17), not a query port. |
| PLN-129 file cleanup (output folder + zip) | Belongs to the run; `DeleteAsync` removes only the database rows for now. |

## 3. Performance notes

- All reads are `AsNoTracking` projections into DTOs; no entity is materialised on read paths. Each read is one round trip.
- **BE_Execution_Search month filter made sargable.** Legacy: `DATEPART(MONTH, @date) = DATEPART(MONTH, executionStartTime) AND DATEPART(YEAR, …)` (a function on the column, so no seek is possible). Port: `executionStartTime >= @from AND executionStartTime < @to` (same on `executionEndTime`). The result is the same; see the parity test.
- **BE_Reports_Search**: `INNER JOIN surveysReports … SELECT DISTINCT` became `WHERE EXISTS (…)`. Same rows, no sort/distinct operator; `UNQ_surveysReports (reportId, surveyId)` covers the probe.
- Writes: `ExecuteDelete` / `ExecuteUpdate` for set-based deletes and toggles. Report create/update is one `SaveChanges` (one transaction) instead of 3+ separate SP calls.
- `GetAsync` (report) loads two small collections in a single query. Split query was not used: a report has 1–2 survey links and a few questions, and `AsSplitQuery` needs the Relational package in the Application layer.
- No compiled queries: these are admin screens, not a hot path.
- Parameters are always EF parameters (plan reuse). `Contains` is used only on 2–n question ids chosen on a form.

**Indexes.** None are needed at current volumes (sandbox: 2 executions, 5,022 instances, 37 reports). `executions` has no index besides its PK. If production grows to thousands of executions, consider (not created):

```sql
CREATE NONCLUSTERED INDEX IX_executions_campaignId ON dbo.executions (campaignId)
    INCLUDE (statusId, executionStartTime, executionEndTime);
CREATE NONCLUSTERED INDEX IX_executionReportsInstances_executionId ON dbo.executionReportsInstances (executionId); -- speeds up the delete
```

`UNQ_executionReportsInstances` leads with `reportSetId`, so it does not help `WHERE executionId = @id`.

## 4. Differences from the legacy procedures

| # | Area | Legacy | Port | Kind |
|---|---|---|---|---|
| 1 | Search order | `ORDER BY executionEndTime DESC` (ties random) | adds `executionId DESC` | stable order, same rows |
| 2 | Schedule label with no schedule | `CONCAT(NULL,'-',NULL)` = `"-"` | `null` | display only |
| 3 | Search status name | not returned | `StatusName` added; flags CanEdit / CanRun / CanDownload (PLN-128) | additive |
| 4 | Edit while status 22 / 23 | hidden in the grid only | refused by the server (`PLN-128`) | fix (D-33) |
| 5 | Execution delete when `reportSetsExecutions` rows exist | instances deleted, then FK error (partial delete) | refused before anything is deleted | fix (D-04) |
| 6 | Execution delete | 2 statements, no transaction | one transaction | fix (D-04) |
| 7 | Update of an execution | names read-only on the form | names regenerated from the new definition | assumption: avoids a name that contradicts the definition |
| 8 | Fields of other interval types | whatever the page sent | stored as NULL | cleaner rows |
| 9 | Type 2 range, Arabic name | not documented in the catalogue | `من شهر A الي شهر B` (mirrors the type-1 wording) | **assumption, confirm** |
| 10 | Report delete | any type via SP; grid allowed 7/8 | only 7/8 (`PLN-171`) | fix (D-33) |
| 11 | Report delete when used by report sets | FK cascade silently deleted the campaign report sets and their generated instances | refused (`ConflictException`) | **behaviour change, confirm** |
| 12 | Percentage numerator / denominator | by row position | by `questionOrder` 0 / 1 | fix (D-32) |
| 13 | Edit sum/percentage report | always `isActive = 1` | kept (`PLN-174`) | same |
| 14 | Report question replace | delete all + reinsert | diff (same end state) in one transaction | same result |
| 15 | `LIKE` wildcards | `%`, `_`, `[` in the search term act as wildcards | escaped (`ESCAPE '\'`) | edge case |
| 16 | English-name search with Arabic text | nvarchar parameter vs varchar column | English column searched only when the term fits Latin-1 (`TextSearch`) | project convention |
| 17 | Validation | mostly JavaScript | server: required, from ≤ to, periods belong to the campaign, at least 2 questions, numerator ≠ denominator, questions belong to the survey and are not answer format 1, 255-char limits | fix (D-33) |

NULL handling, collation and isolation: comparisons run in SQL with the database collation (no client evaluation). Optional filters are added only when supplied (no `@p IS NULL OR …` pattern), which also gives better plans. No locking hints were present to preserve.

## 5. Verification

`dotnet test tests/KinAudits.Tests --filter "FullyQualifiedName~ExecutionReportParityTests"` against the restored sandbox. Results on 2026-12-13: **8/8 passed**.

| Test | What it checks |
|---|---|
| `Execution_search_matches_BE_Execution_Search` | 9 filter combinations: same ids, same `executionEndTime` order, same names |
| `Execution_detail_matches_BE_Execution_SelectDetailsById_window` | window start/end = `v_ExecutionDetails` columns for the execution's interval type |
| `Execution_options_match_legacy_lookups` | interval types, statuses, periods, schedules (order + `monthNameEN-year` labels) |
| `Execution_cycle_applies_PLN_120_to_131` | create/update/delete, generated names, `/` → `-`, pending status, PLN-128 refusal, month filter |
| `Report_search_matches_BE_Reports_Search` | 12 filter combinations: same ids in the same order, type names, remarks |
| `Report_detail_and_questions_match_legacy` | every report: header + question set; candidate questions for surveys 1–4 |
| `Report_cycle_applies_PLN_171_to_174` | sum + percentage create, update (re-activation, question replace, numerator/denominator swap), header edit, delete rules, FK cascade |
| `Log_generated_sql` | writes the EF SQL to the test output for review |

**Still to do on realistic volumes** (the sandbox is too small to measure anything): run both versions with `SET STATISTICS IO, TIME ON` on a production copy and compare logical reads for `BE_Execution_Search` (by month) and `BE_Reports_Search`. Expect equal or fewer reads (seekable range, no DISTINCT); the indexes above matter only if `executions` is large.
