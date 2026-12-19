# 05 - Stored procedure logic inventory

Source: `database/legacy-schema/dbo/StoredProcedures/*.sql` (653 procedures), usage from `sp-usage.tsv`.
The per-procedure classification, with tables read and written and a one-line summary, is in `sp-classification.tsv` (same folder). Rule IDs (SP-xxx) below are keyed by procedure name.

Method: a Python scanner (`sp_scan.py`, run with `python -I`) parsed every body. It counted statement types and recorded tables read and written. It also flagged IF/WHILE/CURSOR, temp tables and table variables, TRY/CATCH, TRANSACTION, dynamic SQL, PIVOT, OVER(), aggregates, date functions, CASE, OUTPUT parameters, RETURN and RAISERROR/THROW.
Every non-RPT procedure (the 414 BE_*, the 43 MOB_* and the 39 others) was then read manually, along with all 57 small RPT_* lookup procedures. The 96 large RPT/CWS report procedures were profiled by script (parameters, filters, sentinels, hard-coded ids) and representative ones were read in full.

## 1. Counts

| Category | Count | Meaning for the port |
|---|---:|---|
| CRUD | 211 | Replace with EF Core. Note the defaults and filters listed in section 4. |
| LOOKUP | 204 | Replace with EF Core LINQ queries. Keep the filters, sentinels and sort order. |
| LOGIC | 86 | Business rules. Port each one to a C# service, or keep it and call it (see the per-rule recommendation). |
| REPORT | 93 | Reporting and aggregation for SSRS and the customer web pivots. **Keep in DB.** SSRS stays. |
| DYNAMIC | 0 | No `EXEC(@sql)`, `EXEC @var` or `sp_executesql` anywhere. Every `LIKE '%'+@p+'%'` is parameterised. |
| UNUSED | 59 | Not referenced. Exception: `BE_Product_UpdateNames` is "UNUSED" in the usage map but is EXEC'd by 5 procedures, so it is classified LOGIC. |
| **Total** | **653** | |

Usage x category (from the TSV): backend 408 (CRUD 200, LOOKUP 131, LOGIC 73, REPORT 4); ssrs 89 (REPORT 89); backend,reportsite 58 (LOOKUP 54, LOGIC 3, CRUD 1); mobile 32 (LOOKUP 18, LOGIC 8, CRUD 6); UNUSED 60 (59 UNUSED + `BE_Product_UpdateNames`); backend,mobile 3; reportsite 2; backend,ssrs 1.

Scanner totals across all 653: cursors 6 procs, WHILE 10, TRY/CATCH 27, THROW 35, OUTPUT params 13, temp tables / table variables 4, window functions 4 (ROW_NUMBER in SSRS logs), explicit transactions **0**, dynamic SQL **0**, PIVOT keyword 0 (the "pivots" use correlated sub-queries), `rpt_FnSplit` CSV splitting 100.

**Keep rule:** every procedure whose usage includes `ssrs` must stay in the database unchanged while SSRS stays, whatever its category. That covers the 89 ssrs REPORT procedures plus `BE_CalculationMethods_SelectAll`. The 4 `CWS_*` pivots (backend) are REPORT and should also stay in the DB. Call them through `Database.SqlQuery<T>($"EXEC ...")`.

## 2. Common patterns referenced by the rules

- **P-UNIQ (name uniqueness).** `IF (SELECT COUNT(*) ... WHERE <ArabicName> = @x [AND scope] [AND id != @id]) > 0 THROW 50000,'THROW Arabic Duplicate Error ',1 ELSE IF (... <EnglishName> = @y ...) > 0 THROW 60000,'THROW English Duplicate Error ',1 ELSE <INSERT|UPDATE>`. The Arabic name is checked first. THROW aborts the batch, so later statements run only when no duplicate exists. No unique index backs any of these name columns, so the check is the only guard and it is racy (no transaction or locking hint). Comparison uses the database collation: run the check as an EF query translated to SQL, not in memory. A NULL name never matches (`= NULL`).
  - Port: a C# validator in the service, plus a domain error carrying the same codes (50000 Arabic, 60000 English) so the UI messages keep working. For true safety, wrap the check and the write in one transaction using `IsolationLevel.Serializable`.
- **P-AUTOLINK (question auto-linking).** When an entity is created, every question of its survey is linked: `surveysQuestions WHERE surveyId = N` is inserted into `<entity>Questions(<entityId>, questionId)` and `isActive` takes the column default. Survey ids: 1 = manufacturer/shelf, 2 = cooler, 3 = brand, 4 = product.
- **P-UPSERT.** `IF EXISTS(link) UPDATE isActive ELSE INSERT`, or the error-driven form `BEGIN TRY INSERT END TRY BEGIN CATCH UPDATE END CATCH`. The error-driven form also turns *any* insert error (an FK error, for example) into an update.
- **P-CASCADE-ON-ERROR.** `BEGIN TRY DELETE parent END TRY BEGIN CATCH DELETE children; DELETE parent END CATCH`. This is a manual cascade that fires only when the first delete fails (FK violation).
- **P-SINGLE-OR-ALL.** For a CSV id list, if the ids map to more than one distinct parent id the result is `-99` ("all"), otherwise the single parent id.

---

## 3. LOGIC procedures (SP-001 to SP-086)

Unless stated otherwise, no procedure uses `BEGIN TRAN`, `SET XACT_ABORT` or locking hints. Every multi-statement write below is **non-atomic**. A statement-level error (for example a constraint violation) does not stop the following statements unless it was raised by THROW.

### A. Master data with uniqueness validation (P-UNIQ)

#### SP-001 `BE_Brand_Insert` (backend)
- **Purpose:** create a brand and link all brand-survey questions to it.
- **Params:** `@brandName nvarchar(255)`, `@brandNameEN varchar(255)`, `@manufacturerId`, `@isActive`, `@remarks`, `@segmentId`, `@brandIdOutput bigint OUTPUT`.
- **Logic:** (1) P-UNIQ on `brands.brandName` and then `brandNameEN`. The check is **global**, not per manufacturer. (2) INSERT the brand. (3) `@brandIdOutput = SCOPE_IDENTITY()`. (4) A cursor over `surveysQuestions WHERE surveyId = 3` inserts `brandsQuestions(brandId, questionId)` for each question (P-AUTOLINK). (5) Re-select `@brandIdOutput = brandId FROM brands WHERE brandName = @brandName AND manufacturerId = @manufacturerId AND isActive = 1`. If the brand was created inactive, the identity from step 3 is kept.
- **Tables:** R brands, surveysQuestions. W brands, brandsQuestions.
- **Transaction:** none. If linking fails part way, the brand exists with only some of its questions linked.
- **Edge cases:** names are unique across all manufacturers. The cursor is LOCAL/GLOBAL default and is not deallocated on error.
- **Port:** C# service. One `SaveChanges` adds the brand and its `BrandsQuestions` (set-based from `SurveysQuestions.Where(s => s.SurveyId == 3)`), which gives an implicit transaction.

#### SP-002 `BE_Brand_Update` (backend)
- **Params:** names, `@manufacturerId`, `@isActive`, `@remarks`, `@segmentId`, `@Original_brandId`, `@brandId`.
- **Logic:** (1) P-UNIQ excluding `brandId = @brandId`. (2) UPDATE all columns `WHERE brandId = @Original_brandId`. (3) Return the row. (4) **`EXEC BE_Product_UpdateNames`** (SP-036), which regenerates the names of every product.
- **Tables:** W brands, plus products through SP-036.
- **Transaction:** none. The name regeneration runs after the update commits.
- **Edge cases:** the exclusion uses `@brandId` while the update uses `@Original_brandId`. These are the same in practice.
- **Port:** C# service. Call the shared `ProductNameGenerator` (SP-036) after saving, ideally only for the brand's products.

#### SP-003 `BE_Manufacturer_Insert` (backend)
- **Params:** `@manufacturerName`, `@manufacturerNameEN`, `@logoPath`, `@isProvideCoolers bit`, `@isActive`, `@remarks`.
- **Logic:** (1) P-UNIQ (global). (2) Inside `BEGIN TRY`: INSERT the manufacturer (`logoImgPath = @logoPath`). (3) A cursor links every `surveysQuestions.surveyId = 1` question into `manufacturersQuestions`. (4) **If `@isProvideCoolers = 1`**, a second cursor also links every `surveyId = 2` (cooler) question. (5) `BEGIN CATCH` is **empty**: every error is swallowed. Nothing is returned (no id, no row).
- **Tables:** R manufacturers, surveysQuestions. W manufacturers, manufacturersQuestions.
- **Transaction:** none. Errors are swallowed, so a partial insert (manufacturer created, questions missing) is silent. An open cursor is left allocated after an error.
- **Port:** C# service, with AUTOLINK for survey 1 plus survey 2 when coolers are provided. Do **not** swallow errors.

#### SP-004 `BE_Manufacturer_Update` (backend)
- **Logic:** P-UNIQ excluding `@manufacturerId`. UPDATE `WHERE manufacturerId = @Original_manufacturerId`. Return the row.
- **Edge cases:** switching `isProvideCoolers` from 0 to 1 does **not** link the cooler questions. The cooler links are created only at insert time (or later through `BE_ManufacturerQuestions_Update`).
- **Port:** C# validator and EF update.

#### SP-005 `BE_Category_Insert` / SP-006 `BE_Category_Update` (backend)
- **Insert:** P-UNIQ on categoryName/NameEN (global). INSERT `classificationId, categoryName, categoryNameEN, categoryShortName, remarks`. `@parentCategoryId` and `@segmentId` are **ignored** and `isActive` takes its default (1). Returns the row.
- **Update:** P-UNIQ excluding `@Original_categoryId`. UPDATE (including isActive). No row returned. Then **`EXEC BE_Product_UpdateNames`**.
- **Port:** C# validator and EF. After an update, regenerate the names of the affected products (SP-036).

#### SP-007 `BE_Campaign_Insert` / SP-008 `BE_Campaign_Update` (backend)
- **Insert:** P-UNIQ on campaignName/NameEN (global). INSERT `dealId, reportScopeId, isPublished, publishNotes, isConfigured, isActive, remarks`. Returns `SELECT * WHERE campaignId = SCOPE_IDENTITY()`.
- **Update:** P-UNIQ excluding `@campaignId`. Updates names, reportScopeId, isPublished, publishNotes, isActive and remarks. **`dealId` and `isConfigured` are not updatable here** (`isConfigured` changes only through `BE_Campaign_isConfigured`).
- **Port:** C# validator and EF.

#### SP-009 `BE_Chain_Insert` / SP-010 `BE_Chain_Update` (backend)
- P-UNIQ on chainName/NameEN (global). Insert or update `chainName, chainNameEN, isActive, remarks`. Both return the row. The update excludes `@chainId`.
- **Port:** C# validator and EF. Note the placeholder chain `chainId = -1`, which searches exclude (section 4).

#### SP-011 `BE_City_Insert` / SP-012 `BE_City_Update` (backend)
- P-UNIQ on cityName/NameEN (global). Insert `cityName, cityNameEN, isActive` and return the row. The update excludes `@Original_cityId`, updates by `@Original_cityId` and returns the row by `@cityId`.
- **Port:** C# validator and EF.

#### SP-013 `BE_Classifications_Insert` / SP-014 `BE_Classifications_Update` (backend)
- P-UNIQ on classificationName/NameEN (global). Writes `parentClassificationId, segmentId, isParentClassification, isActive, remarks`. Both return `SELECT *`. The update excludes `@classificationId`.
- **Port:** C# validator and EF.

#### SP-015 `BE_Deal_Insert` (backend)
- **Logic:** P-UNIQ scoped **per customer**: `dealName = @dealName AND customerId = @customerId`, and the same for NameEN. INSERT `customerId, accessVisitLog, autoReporting, monitorProgress, isPublished, publishNotes, isActive, remarks`. Returns the row **without `dealId`**.
- **Port:** C# validator (per-customer scope) and EF. Return the id.

#### SP-016 `BE_Deal_Update` (backend)
- **Logic:** P-UNIQ checked **globally** (no customerId scope) excluding `@originalDealId`. This is inconsistent with SP-015, so a deal name used by another customer blocks the update. It updates every column including customerId and returns the row (without dealId).
- **Port:** C# validator. Decide with the business whether the scope is per customer (insert) or global (update), and document the choice.

#### SP-017 `BE_District_Insert` / SP-018 `BE_District_Update` (backend)
- P-UNIQ on districtName/NameEN, **global** (not per region). Writes `regionId, isActive, remarks` and returns the row. The update excludes `@districtId`.
- **Port:** C# validator and EF.

#### SP-019 `BE_Industry_Insert` / SP-020 `BE_Industry_Update` (backend)
- P-UNIQ on industryName/NameEN. The insert writes names and remarks (isActive takes its default, 1) and returns the row. The update excludes `@industryId`, updates by `@Original_industryId` (including isActive) and returns nothing.
- **Port:** C# validator and EF.

#### SP-021 `BE_Outlet_Insert` (backend)
- **Params:** 18 outlet fields including `@distrctId` (sic), `@coord_X`, `@coord_Y`, `@creatorUserId`, and `@outletoutID OUTPUT`.
- **Logic:** P-UNIQ scoped **per district** (`outletName = @outletName AND districtId = @distrctId`, then NameEN). INSERT with **`coord_X` mapped to `coord_Lat` and `coord_Y` to `coord_Long`**. OUTPUT the new id. `creationDate` takes its column default.
- **Port:** C# validator (per district) and EF.

#### SP-022 `BE_Outlet_Update` (backend)
- P-UNIQ per district excluding `@outletId`. UPDATE all columns by `@Original_outletId` (the same X/Y to Lat/Long mapping). Returns nothing.
- **Port:** C# validator and EF.

#### SP-023 `BE_PackSizeUnit_Insert` / SP-024 `BE_PackSizeUnit_Update` (backend)
- P-UNIQ on sizeUnitName/NameEN. Writes `sizeUnitLetters, sizeUnitLettersEN, unitValue, isActive`. The insert returns nothing. The update excludes `@sizeUnitId` and then runs **`EXEC BE_Product_UpdateNames`** (the unit letters are part of product names).
- **Port:** C# validator and EF. The update triggers product name regeneration.

#### SP-025 `BE_PackType_Insert` / SP-026 `BE_PackType_Update` (backend)
- P-UNIQ on packTypeName/NameEN. The insert returns nothing. The update excludes `@packTypeId`, updates by `@Original_packTypeId`, returns the row, then runs **`EXEC BE_Product_UpdateNames`**.
- **Port:** C# validator and EF, plus name regeneration.

#### SP-027 `BE_Region_Insert` / SP-028 `BE_Region_Update` (backend)
- P-UNIQ on regionName/NameEN, **global** (not per city). Writes `cityId, isActive` and returns the row. The update excludes `@Original_regionId`.
- **Port:** C# validator and EF.

#### SP-029 `BE_Segment_Insert` / SP-030 `BE_Segment_Update` (backend)
- P-UNIQ on segmentName/NameEN. The insert writes `industryId, storedInCoolers, remarks` (isActive defaults to 1) and returns nothing. The update excludes `@Original_segmentId`, includes isActive and returns the row.
- **Port:** C# validator and EF.

#### SP-031 `BE_reportSets_Insert` (backend)
- **Params:** campaign, names, calculationMethodId, outlet/outletType/chain, industry/segment/classification/packUse/category, `@reportId`, `@answer`, `@presentationFormId`, `@surveyId`, publish fields, `@groupedBy`, `@HeaderGroupedBy`.
- **Logic:** (1) P-UNIQ on reportSetName/NameEN **per campaign**. (2) `INSERT reportSets ... SELECT surveysReports.surveyReportId, ... FROM surveysReports WHERE surveyId = @surveyId AND reportId = @reportId`. The report set is bound to the survey-report pair. **If no `surveysReports` row exists, nothing is inserted and no error is raised.** (3) Return the new row joined to the report name via `SCOPE_IDENTITY()`.
- **Port:** C# service. Resolve `SurveyReportId` explicitly and raise an error when the mapping is missing (decide whether to keep the silent behaviour).

#### SP-032 `BE_reportSets_Update` (backend)
- P-UNIQ per campaign excluding `@reportSetId`. Sets `surveyReportId` to the scalar sub-query for (surveyId, reportId), which becomes **NULL if there is no mapping**. Updates all columns. Returns nothing.
- **Port:** C# service, same as SP-031.

### B. Product naming

#### SP-033 `BE_Product_Insert` (backend)
- **Params:** `@packId, @categoryId, @brandId, @productName nvarchar, @productNameEN (ignored), @isActive, @remarks`.
- **Logic:** (1) INSERT the product. `productName` is the caller's Arabic value. **`productNameEN` is generated** as `brands.brandNameEN + ' ' + categories.categoryNameEN + ' ' + CAST(packs.packSize AS nvarchar) + ' ' + packSizeUnits.sizeUnitLettersEN + ' ' + packTypes.packTypeNameEN` (the `@productNameEN` parameter is ignored). (2) A cursor links every `surveyId = 4` question into `productsQuestions` (P-AUTOLINK). (3) Return the row (`SCOPE_IDENTITY()`).
- **Tables:** R brands, categories, packs, packSizeUnits, packTypes, surveysQuestions. W products, productsQuestions.
- **Edge cases:** there is no name check, but the table constraint `UNQ_products_properties (brandId, packId, categoryId)` rejects a duplicate product. The proc then continues with `@productID = NULL` and tries to insert question links for a NULL product. If any name part is NULL (for example no EN letters), `productNameEN` is NULL. `CAST(float AS nvarchar)` gives at most 6 significant digits (`1234567` becomes `1.23457e+006`).
- **Port:** C# `ProductService.Create`. Generate the name in C# and reproduce the float formatting (`G6`-like) if exact parity matters. Add the links set-based in the same `SaveChanges`.

#### SP-034 `BE_Product_API_Insert` (backend)
- Identical to SP-033, but it returns only `SELECT @productID AS ProductId`. Used by the product import API.
- **Port:** the same service method as SP-033.

#### SP-035 `BE_Product_Update` (backend)
- **Logic:** THROW 50000 if another product has the same **Arabic** `productName` (no EN check). Otherwise UPDATE pack/category/brand/productName/isActive/remarks with **`productNameEN` regenerated** using the SP-033 formula. Return the row.
- **Port:** C# service. Uniqueness here is on the Arabic name, while insert has none (insert relies on the brand+pack+category constraint).

#### SP-036 `BE_Product_UpdateNames` (usage: UNUSED, but EXEC'd by SP-002, SP-006, SP-024, SP-026, SP-037)
- **Purpose:** regenerate denormalised product names after any change to master data.
- **Logic:** three set-based UPDATEs over **all products** (inner joins packs, packSizeUnits, packTypes, categories, brands and manufacturers, so products whose joins are missing are skipped):
  1. `productNameEN = brandNameEN + ' - ' + categoryNameEN + ' ' + CAST(packSize AS varchar(255)) + '' + sizeUnitLettersEN + ' ' + packTypeNameEN`
  2. `productName = brandName + ' - ' + categoryName + ' ' + CAST(packSize AS varchar(255)) + '' + sizeUnitLetters + ' ' + packTypeName` (**overwrites the user-entered Arabic name**)
  3. `productAlias = brandNameEN + ' - ' + CAST(packSize AS varchar(255)) + '' + sizeUnitLettersEN`
- **Edge cases:** the format differs from SP-033/SP-035 (`' - '` separator, no space before the unit letters). A product's name therefore changes format the next time any brand, category, pack, pack type or size unit is updated. The update is a full-table rewrite on every master-data edit (locking and performance). There is no transaction across the 3 updates.
- **Port:** C# `ProductNameGenerator` with both formats documented. Agree one canonical format with the business, apply it only to the affected products, and run it in the same transaction as the triggering update. (`ExecuteUpdateAsync` is set-based and keeps performance.)

#### SP-037 `BE_Pack_Update` (backend)
- UPDATE the pack (size, unit, use, type, roundedSize, isActive, remarks), return the row, then **`EXEC BE_Product_UpdateNames`**. There is no uniqueness check, but `UNQ_packs_properties (packSize, sizeUnitId, packTypeId, packUseId)` applies.
- **Port:** C# service and name regeneration.

### C. Question-link upserts (P-UPSERT)

#### SP-038 `BE_ManufacturerQuestions_Update` / SP-039 `BE_ProductQuestion_Update` / SP-040 `UpdateBrandQuestions` (backend)
- **Logic:** `IF EXISTS (SELECT 1 FROM <x>Questions WHERE <x>Id = @id AND questionId = @questionId) UPDATE isActive = @isActive ELSE INSERT (<x>Id, questionId, isActive)`. The tables have unique `(questionId, <x>Id)`.
- **Port:** C# upsert (`FirstOrDefault` then add or modify). Run it in a transaction if concurrent calls are possible.

#### SP-041 `BE_CoolerQuestion_Update` (backend)
- Same upsert as SP-038, on **`coolersQuestions`**. **That table does not exist in the schema**, so the procedure fails at runtime, as do all `BE_CoolerQuestion_*` procedures. Cooler questions live in `manufacturersQuestions` (survey 2) and answers in `manufacturersSurveys.isCoolerAnswer`.
- **Port:** do not port. Confirm with the team that the cooler-question UI is dead. If it is not, port it to `manufacturersQuestions`.

### D. Campaign configuration

#### SP-042 `BE_CampaignsProducts_Insert` (backend)
- **Logic:** (1) TRY INSERT `campaignsProducts(campaignId, productId)`, with an empty CATCH (duplicates on `UNQ_campaignsProducts` are ignored). (2) TRY `INSERT campaignsBrands SELECT @CampaignId, brandId FROM products JOIN brands WHERE productId = @ProductId`, with an empty CATCH. **Adding a product also adds its brand to the campaign.** The INSERT has no column list and relies on column order.
- **Port:** C# `CampaignService.AddProduct`: insert if missing, and ensure the brand link if missing.

#### SP-043 `BE_CampaignsBrands_Delete` / SP-044 `BE_CampaignsManufacturers_Delete` / SP-045 `BE_CampaignsProducts_Delete` (backend)
- **Logic (P-CASCADE-ON-ERROR):** TRY DELETE `campaigns<X>` for (campaignId, entityId). In CATCH (normally the FK violation from `campaigns<X>Questions`), DELETE the child `campaigns<X>Questions` rows for that campaign entity (all report sets), then DELETE the link again.
- **Edge cases:** removing a brand does **not** remove the products of that brand. Removing a product does not remove its brand (the reverse of SP-042).
- **Port:** C# service that explicitly deletes the children and then the link, in one `SaveChanges`.

#### SP-046 `BE_CampaignsBrandsQuestions_Insert` / SP-047 `BE_CampaignsManufacturersQuestions_Insert` / SP-048 `BE_CampaignsProductsQuestions_Insert` (backend)
- **Params:** `@campaing<X>Id` (sic), the question id (named `@reportId` in the brand version), `@<x>Id`, `@reportSetId`, `@surveyId` (unused).
- **Logic:** (1) If no `<x>Questions` row exists for (entity, question) **whose question also appears in any `reportsQuestions` row**, INSERT the link with `isActive = 1`. Otherwise UPDATE the link to `isActive = 1` (reactivate). (2) INSERT `campaigns<X>Questions(campaign<X>Id, reportSetId, surveyQuestionId)` using the link's surveyQuestionId (joined to questions).
- **Edge cases:** if the link exists but the question is in no report, step 1 tries a duplicate INSERT. The unique violation is a statement error and step 2 still runs. In step 2, a duplicate PK (`campaign<X>Id, surveyQuestionId, reportSetId`) raises an error for brands and products but **is swallowed for manufacturers** (TRY/CATCH).
- **Port:** C# service: ensure the link is active, then add the campaign-question row if missing.

#### SP-049 `BE_CampaignsBrandsQuestions_ValidateCount` / SP-050 `BE_CampaignsProductsQuestions_ValidateCount` / SP-051 `BE_CampaignsCoolerQuestions_ValidateCount` (backend)
- **Logic:** if the campaign entity already has questions **other than `@questionId`** assigned, return `COUNT(DISTINCT surveyQuestionId) AS Count, <entity name> AS Name`. Otherwise return the constants `'0', 'Brand'|'Product'|'Manufacturer'`. The cooler variant counts only `surveysQuestions.surveyId = 1 AND isCoolerQuestion = 1`.
- **Edge cases:** the threshold or decision is made in the legacy backend code (not visible here). Find and port it together with this query.
- **Port:** C# query (LINQ) inside the campaign validation service.

#### SP-052 `BE_CampaignsVisits_Insert` (backend)
- **Logic:** (1) If the campaign has no `campaignsDistricts` row for the district of the visit's outlet, INSERT one, so **assigning a visit auto-adds its district to the campaign**. (2) INSERT `campaignsVisits(campaignId, campaignDistrictId, campaignVisitFreqNo, visitId)` with `campaignVisitFreqNo = COUNT(campaignsVisits for this campaign and visit) + 1`.
- **Edge cases:** the PK is `(campaignId, visitId)`, so the count is always 0, the frequency is always 1, and a second call fails with a PK violation.
- **Port:** C# service in the same transaction.

### E. Periods, schedules, executions and report instances

#### SP-053 `BE_periods_Insert` (backend)
- **Logic:** THROW **70000** `'THROW Periods OverlapError '` if a period of the same campaign has `@fromdate BETWEEN fromDate AND toDate` or `@toDate BETWEEN fromDate AND toDate`. Otherwise INSERT and return the row.
- **Edge cases:** a new period that **encloses** an existing one is not detected. `from <= to` is not validated. BETWEEN is inclusive, so adjacent periods sharing a boundary day count as overlapping.
- **Port:** C# validator. Reproduce the inclusive endpoint test, and decide whether to also add the enclosure test.

#### SP-054 `BE_periods_Update` (backend)
- Same overlap test excluding `@periodId` (THROW 70000), then UPDATE all columns.
- **Port:** C# validator.

#### SP-055 `BE_periods_Delete` (backend)
- **Logic:** DELETE every `executions` row with `fromPeriodId = @periodId OR toPeriodId = @periodId`, then DELETE the period.
- **Edge cases:** `executionReportsInstances` references executions without a cascade, so the first DELETE fails if an execution has report instances. The second DELETE then fails on FK_executions_periods. No transaction.
- **Port:** C# service. Decide whether to block (recommended) or cascade explicitly (instances, then parameters, then executions, then the period).

#### SP-056 `BE_Schedule_Insert` (backend)
- **Logic (get-or-create):** TRY INSERT `schedules(monthNo, year, isActive, remarks)` and OUTPUT the new id. CATCH (unique `UNQ_schedules_months_years`): OUTPUT the `scheduleId` of the existing **active** schedule for that month and year. The OUTPUT is NULL if the existing one is inactive.
- **Port:** C# `GetOrCreateSchedule(month, year)`.

#### SP-057 `BE_Execution_UpdateStatus` (backend)
- **Logic:** (1) UPDATE `statusId = @statusId, executionEndTime = GETDATE()` (always). (2) If `@statusId = 22`, set `executionStartTime = GETDATE()`. (3) If `@statusId = 23`, set `executionEndTime = GETDATE()` again.
- **Edge cases:** status 22 (start) also overwrites the end time. Any status change stamps the end time. Server local time is used.
- **Port:** C# state transition in `ExecutionService`. Execution statuses are `statuses.statusTypeId = 2`. Keep 22 = started and 23 = finished, and keep the server-time semantics.

#### SP-058 `BE_Execution_Delete` (backend)
- DELETE `executionReportsInstances WHERE executionId`, then DELETE `executions`. `executionReportsParameters` has a non-cascading FK to instances, so this fails when parameters exist. Non-atomic.
- **Port:** C# service: delete parameters, then instances, then the execution, in one transaction.

#### SP-059 `BE_ExecutionReportInstances_Search` (backend)
- **Purpose:** list the generated report instances of an execution for the customer report browser.
- **Logic:** DISTINCT instances joined to reportSets, surveysReports, campaigns, campaignsVisits, visits, visitDetails and outlets. Location names come from LEFT joins.
  - Filters: `executionId`. City, region and district are NULL = all.
  - Chain: `NULL` = all, `-88` = outlet has a chain, `-77` = outlet has no chain, otherwise equal.
  - `outletTypeId` NULL = all. `RS.surveyId = @surveyId` and `SR.reportId = @reportId` (mandatory). `exportFormatId = 1`.
  - Running parameters from view `BE_ReportRunningParameters`: parameterId 24 = industry, 25 = segment, 22 = category, 51 = packUse (each NULL = all).
  - Only instances whose campaign has **a completed visit (`statusId = 3`) with `endTime` between `@start` and `@end`**.
  - ORDER BY reportSetId, cityId, regionId.
- **Port:** LINQ query in C#. Keep the magic parameter ids as named constants.

#### SP-060 `BE_ReportTemplate_SelectByReportInstance` (backend)
- **Logic:** resolves the SSRS template of an instance: `reportTemplates` where `reportTypeId = reports.reportTypeId` (via reportSet, then surveysReports, then reports) **and** `reportTemplates.surveyId = reportSets.surveyId`, **and** a `reportTemplatesPresentations` row exists for `reportSets.presentationFormId`.
- **Port:** LINQ in the report-rendering service. `RPT_LKP_ReportTemplate` applies the same rule by (reportId, presentationFormId, surveyId) for the report site.

#### SP-061 `BE_Questions_DeleteReport` (backend)
- **Logic:** (1) DELETE **every report** that contains `@questionId` in `reportsQuestions`. (2) DELETE every report with no `reportsQuestions` at all (orphans, database-wide).
- **Edge cases:** deleting one question removes shared multi-question reports. Step 2 also deletes unrelated reports that were just created and have no questions yet. Report deletion cascades depend on FKs.
- **Port:** C# service. Confirm the intended behaviour first, because it is likely too broad.

### F. Report-parameter derivation and header text

#### SP-062 to SP-068 `BE_ReportParameterValue_Get{Category, Classification, Industry, IndustryByBrand, PackUseId, Segment, SegmentByBrand}` (backend)
- **Input:** a CSV of productIds (or brandIds for the `ByBrand` variants), split with `rpt_FnSplit`.
- **Logic (P-SINGLE-OR-ALL):** walk products, then category, classification, segment, industry (or pack, then packUse; or brand, then segment, then industry). If `COUNT(DISTINCT parentId) > 1`, return `'-99'` as `Value`. Otherwise return the DISTINCT parent id (no row when nothing matches).
- **Use:** fills SSRS parameters when the user picks several products: the shared hierarchy level if there is one, otherwise "all".
- **Port:** a C# helper `DeriveSingleOrAll(ids, selector)`.

#### SP-069 `RPT_Categories_ByProductIds` / SP-070 `RPT_PackUses_ByProductIds` (backend, reportsite)
- The same P-SINGLE-OR-ALL rule, returning `-99` (int, unnamed column) or the distinct `categoryId` / `packUseId`.
- **Port:** the same helper.

#### SP-071 `BE_CommaSeparated_GetAllBrandManufactureNames` (backend)
- **Logic:** split `@manufactureId` and `@brandId` CSVs into table variables. Loop while unprocessed manufacturers remain: take `TOP 1` (no ORDER BY) from each list and mark it processed by value. If the brand value is neither `'-99'` nor `''`, the manufacturer name is the brand's manufacturer EN name, otherwise the manufacturer's EN name. Append `manufacturerNameEN-brandNameEN , `, or `manufacturerNameEN , ` when the brand name is empty. Return `'' AS Ids, @Output AS Names`, which keeps the trailing `' , '`.
- **Edge cases:** pairing is positional and non-deterministic (TOP 1 without ORDER BY). Duplicate ids are marked together. The `#ParameterName` columns are `varchar(150)`, so Arabic text would be lost (EN names only).
- **Port:** a C# string builder over the ordered id lists.

#### SP-072 `RPT_GetAllBrandManufactureNames` (reportsite)
- A variant of SP-071 driven by the manufacturer list: for each non-empty manufacturer value it pairs the next brand value. It outputs `manufacturerNameEN-brandNameEN , ` or `manufacturerNameEN , ` when the brand is NULL, and returns it through `#Result`.
- **Port:** the same C# helper (a flag for the manufacturer-driven variant).

### G. Link inserts that signal duplicates and outlet import

#### SP-073 `BE_OutletSegment_Insert` / SP-074 `BE_OutletTypeSegment_Insert` / SP-075 `BE_PackSegment_Insert` (backend)
- **Logic:** TRY INSERT the link (PK on the pair). On success the OUTPUT is `-1`. In CATCH (duplicate) the OUTPUT is the existing row's first key: `outletId`, `outletTypeId` or `segmentId` (sic: PackSegment returns segmentId). The caller treats a value other than -1 as "already exists".
- **Port:** C# `Exists` check. Return a result enum instead of the -1 or id convention, but keep the API contract if the UI depends on it.

#### SP-076 `RPT_Outlet_Insert_Batch` (backend, reportsite)
- **Purpose:** bulk outlet import (Excel upload).
- **Logic:** INSERT an outlet with an explicit `creationDate` and no coordinates or image. OUTPUT `SCOPE_IDENTITY()`. **No duplicate check.** The caller first resolves names with `RPT_Chains_GetByChainName`, `RPT_Districts_GetByDistrictName` and `RPT_OutletTypes_GetByTypeName`, then dedupes with `RPT_Outlets_Check_ByOutletNameDistrictId` (Arabic name and district). The NameEN uniqueness enforced by SP-021 is **not** applied.
- **Port:** a C# import service that does lookup, dedupe and insert in one transaction per batch.

### H. Visit lifecycle (planning, mobile execution and answers)

#### SP-077 `BE_Visit_Insert` (backend) / SP-078 `InsertVisit` (mobile)
- **Logic:** `@CountofDuplicates = COUNT(*) FROM visits WHERE employeeId, scheduleId and outletId match`, **including inactive (soft-deleted) visits**. INSERT the visit with `visitFreqNo = count + 1`, `assignedDate` and `isActive`. OUTPUT the new id. The IF and ELSE branches are identical. The two procedures are identical.
- **Edge cases:** soft-deleted visits still count (see SP-079), so frequency numbers can have gaps. Two concurrent inserts can get the same number.
- **Port:** C# `VisitService.Plan`. Compute `max/count + 1` in a serializable transaction and keep the "count including inactive" semantics or fix them deliberately.

#### SP-079 `BE_Visit_Delete` (backend) / SP-080 `DeleteVisit` (mobile)
- **Logic:** (1) Read the visit's employeeId, scheduleId, outletId and `visitFreqNo` (the target). (2) TRY a hard DELETE. In CATCH (FK from visitDetails, campaignsVisits or surveys), **soft delete** with `isActive = 0`. (3) A cursor over the **active** visits with the same employee, schedule and outlet: for each row with `visitFreqNo > target`, `UPDATE visits SET visitFreqNo = n-1 WHERE <same keys> AND visitFreqNo = n`. That UPDATE has no isActive filter, so inactive rows with the same number are renumbered too.
- **Edge cases:** the cursor order is unspecified. When a visit is soft deleted it keeps its number, which then collides with the renumbered active visit. Not atomic.
- **Port:** C# `VisitService.Delete`: try the hard delete (or check dependents first), otherwise soft delete. Then one set-based `ExecuteUpdate(v => v.VisitFreqNo - 1)` for active siblings with a greater number, in a transaction.

#### SP-081 `MOB_Visits_StartVisit` (mobile)
- **Logic:** `UPDATE visitDetails SET startTime = GETDATE(), startLatitude = @latitude, startLongitude = @longitude WHERE visitId = @visitId`. The status does not change, there is no guard against restarting, and nothing happens if the visitDetails row is missing. The row is created at planning time by `BE_Visit_InsertDetails` with the default `statusId = 1`.
- **Port:** C# mobile API service. Keep the server clock.

#### SP-082 `MOB_Finish_UpdateVisitStatus` (mobile)
- **Logic:** (1) `UPDATE visitDetails SET statusId = @statusId, endTime = GETDATE(), endLatitude, endLongitude WHERE visitId = @visitId AND statusId <> 3`, so **a completed visit (3) is never changed**. (2) **Always** UPDATE the visited outlet's `coord_Lat/coord_Long` to the finish coordinates, even when the visit was already completed or the coordinates are 0. (3) TRY `remarks = CONVERT(int, ISNULL(remarks, 0)) + 1`: `visitDetails.remarks` (nvarchar) is used as a **finish-attempt counter**. Errors (non-numeric remarks) are swallowed.
- **Port:** C# mobile service in one transaction. Keep the "outlet location learned from the visit" rule (business decision) and the attempt counter (or move it to a proper column with the same semantics).

#### SP-083 `MOB_Finish_WriteBrandsSurveys` / SP-084 `MOB_Finish_WriteManufacturersSurveys` / SP-085 `MOB_Finish_WriteProductsSurveys` (mobile)
- **Logic (P-UPSERT, error-driven):** TRY INSERT `(surveyQuestionId, visitId, answer, answerEN)`. On any error, UPDATE `answer` and `answerEN` WHERE `surveyQuestionId` and `visitId` match. Unique keys: brands and products `(surveyQuestionId, visitId)`; manufacturers `(surveyQuestionId, visitId, coolerEntityNo)` with NULL coolerEntityNo for non-cooler answers.
- **Port:** C# upsert per answer. Batch all answers of a visit in one `SaveChanges`.

#### SP-086 `MOB_Finish_WriteCoolersSurveys` (mobile)
- **Logic:** TRY INSERT `manufacturersSurveys(surveyQuestionId, visitId, answer, answerEN, coolerEntityNo = @coolerNo, isCoolerAnswer = @isCoolerAnswer)`. CATCH: UPDATE answer and answerEN WHERE `surveyQuestionId` and `visitId` match. The update **ignores `coolerEntityNo`**, so resubmitting one cooler's answer overwrites the same question's answer for **every cooler** of that visit.
- **Port:** C# upsert keyed on `(SurveyQuestionId, VisitId, CoolerEntityNo)`. That fixes the bug; flag the behaviour change.

---

## 4. Conventions from CRUD and LOOKUP procedures that EF Core must reproduce

- **Soft delete and activation:** almost every master table has `isActive`. `X_ActivateDeactivate(id, isActive)` toggles it, while `X_Delete` procedures are **hard deletes** (no cascade handling, so they fail on FKs). `X_Search` filters `isActive = @isActive` (default **1**). `X_SearchAll` has no isActive filter. Several selects silently hide inactive rows: `BE_PackType_SelectByID` (isActive=1), `BE_Classifications_SearchBySegment`, all `RPT_LK_*` lists (isActive=1), packs in product and pack-unit searches (`packs.isActive = 1`), mobile lists (`products.isActive`, `brands.isActive`, `industries/segments.isActive`, `<x>Questions.isActive = 1`).
- **"All" sentinels:** BE procedures use **`-1` = all** for id filters. Some use **NULL = all** (classification segment, deal/customer user customerId, question type, report filters, execution filters). RPT and SSRS procedures use **`-99` = all** (CSV `'-99'` for multi-select). `'09/09/1900'` means **no date bound**. In the CWS pivots, `-111` means aggregate all locations as `'ALL'`, and `-99` means group by city (otherwise by region of the city).
  - Caution: `BE_Outlet_Search` and `BE_Outlet_SearchAll` default `@chainId = -1` but test `@chainId IS NULL`, so the default filters `chainId = -1`. `BE_Outlet_SearchVisit` does the same.
- **Chains:** `chainId = -1` is a placeholder row, excluded by `BE_Chain_Search` and `BE_Chain_SearchAll`. In report filters, **`-88` = "Modern Trade Chains"** (outlet has any chain) and **`-77` = "Outlets (chains are not included)"** (chainId IS NULL). `BE_Chains_GetById` and `RPT_LKP_Chains_GetById` return these as virtual rows (Arabic names 'حصري' and 'بدون سلسله').
- **Employees:** `supervisorId = -1` marks a supervisor (`BE_Employee_SelectAllSupervisors`). A NULL supervisorId is returned as 0 (`ISNULL(..., '')`). Employee searches join AspNetUserRoles, so an employee with N roles appears N times, and employees without a login or role disappear.
- **Statuses:** visit statuses are `statuses.statusTypeId = 1`; **`statusId = 3` = completed** and the visitDetails default is 1. Execution statuses are `statusTypeId = 2`, with **22 = started and 23 = finished**. "Completed visit in window" means `visitDetails.statusId = 3 AND endTime BETWEEN @start AND @end`. That window drives cities, regions, districts, chains, outlet types, outlets and counters per execution (`BE_*_SelectbyExecution`, `*_CompleteVisits`, `BE_Counters_*`).
- **Surveys:** 1 = manufacturer/shelf, **2 = cooler** (hidden by `BE_Survey_SelectAll` and `BE_Survey_SelectbyReportId`, appended by `BE_SurveyQuestions_Search` and by `SearchSurveyQuestions` when `@provideCoolers = 1`), 3 = brand, 4 = product.
- **Mobile work list:** every `MOB_Visits_*` list or counter takes the employee's visits with `visits.isActive = 1`, `visitDetails.statusId <> 3` (the total counter takes any status) and **schedule = current month and year of the server clock (`GETDATE()`)**. Pending visits from last month disappear on the 1st. The server time zone matters.
- **Mobile campaign scoping:** mobile manufacturers, brands, products and questions are only those linked through `campaigns<X>Questions`, then `campaigns<X>`, then the campaign of the visit (`campaignsVisits.visitId`). `MOB_ProdSurv_SelectIndustries`, `SelectSegments` and `SelectBrandsBySegment` use comma (cross) joins with OR conditions. Rewrite them in LINQ with EXISTS; do not copy them.
- **Sort orders:** ID DESC for campaigns, deals, choiceLists, questions, reports and reportSets. Executions by `executionEndTime DESC`. Schedules by `year, monthNo`. Choices by `choiceOrder`. Survey questions by `surveysQuestions.questionOrder`. Report questions by `reportsQuestions.questionOrder`. Packs by `sizeUnitId, packTypeId`. Campaign products by `packTypeId, roundedSize, packUseId`. Mobile products by `categoryName, roundedSize`. Many lists have **no ORDER BY** (order not guaranteed).
- **Name search:** `LIKE '%' + @x + '%'` on the Arabic **or** English column, with `@x IS NULL` = all. Several searches have no NULL guard (`BE_ChoiceList_Search*`, `BE_Customer_Search*`, `BE_CustomerUser_Search*`, `BE_Deal_Search*`, `BE_Questions_Search*`, `BE_Classifications_Search*`), so NULL text returns **nothing**. Note the `OR` precedence in `BE_Customer_SearchAll` and `BE_ChoiceList_SearchAll`.
- **Display fallbacks:** `ISNULL(NULLIF(<EN>, ''), <AR>)` (English name falls back to Arabic) in report lookups. Optional text is coalesced to `''` (customers, customer users, deals). Schedule labels are `'MonthEN-Year'` and `'MonthAR-Year'`. In `BE_reportSets_SelectAll` a NULL classification, segment or category shows `'متعدد'` (multiple) and a NULL packUse `'الكل'` (all), and only active report sets are listed. `BE_Outlet_SearchVisit` returns `hasVisit` = `'مخصص'` (assigned) or `'غير مخصص'` (not assigned) for a schedule.
- **Insert defaults set inside procedures:** `BE_ChoiceList_Insert` (isAppRecord=0, isActive=1), `BE_BrandQuestions_Insert` (isActive=1, parameter ignored), `BE_ReportsQuestion_Insert` (isRequiredQuestion=1), `BE_Category_Insert`, `BE_Industry_Insert` and `BE_Segment_Insert` (isActive from the column default). `BE_OutletType_Insert` and `InsertVisitStatus` take a caller-supplied PK.
- **Return-the-row pattern:** most Insert and Update procedures end with `SELECT ... WHERE id = SCOPE_IDENTITY()` (or the id) for TableAdapters. EF returns the tracked entity. `BE_CustomerUser_Insert` returns `WHERE customerId = SCOPE_IDENTITY()` (wrong column), so preserve the *intent*, not the bug.
- **Magic report parameter ids** (`executionReportsParameters.parameterId`): 22 category, 24 industry, 25 segment, 51 packUse (search filters). Header data: 37 ReportName, 38 ProductName, 42 ServeType, 45 BrandName, 47 FromSchedule, 48 ToSchedule, 55 Segment, 57 manufacturerName, 61 OutletTypeName, 62 chainName.
- **`headerGroupedBy`** (`RPT_LKP_*_GetByIds`): 1 = manufacturer names, 3 = brand names, 4 = product names.
- **Calculation methods:** offered only for question types 1 and 2 (`RPT_LK_CalculationMethods_SelectAll`). In the CWS pivots `@calculationMethod = 1` gives a ratio `ROUND(answers/questions, 2)*100 + '%'`, otherwise the raw total. `'NA'` or `'0%'` is shown when there is no data.
- **CSV lists:** `rpt_FnSplit` splits on `,`, trims, and stores each item as **nvarchar(10)** (longer items are truncated).

## 5. Dangerous patterns and defects to handle in the port

**Injection / dynamic SQL.** None. There are 0 dynamic SQL procedures, so injection risk at the procedure level is nil. Keep the EF and `FromSql` calls parameterised (interpolated `FromSql` / `SqlQuery`, never `FromSqlRaw` with concatenation).

**No transactions anywhere (0 `BEGIN TRAN`).** These multi-statement writes are non-atomic:
- SP-001, SP-003, SP-033, SP-034 (entity plus question links)
- SP-002, SP-006, SP-024, SP-026, SP-037 (update plus the product-name rewrite)
- SP-036 (3 updates)
- SP-042 to SP-048 (campaign links)
- SP-052, SP-055, SP-058, SP-061
- SP-079 and SP-080 (delete plus renumber)
- SP-082 (visit plus outlet plus counter)
- `BE_VisitDetails_Delete` (UNUSED: 6-table visit cascade)

**Cursors (6 procs):** `BE_Brand_Insert`, `BE_Manufacturer_Insert` (2 cursors), `BE_Product_Insert`, `BE_Product_API_Insert`, `BE_Visit_Delete`, `DeleteVisit`. All are row-by-row inserts or updates; replace them with set-based EF operations.

**Swallowed errors (empty CATCH):**
- `BE_Manufacturer_Insert` (the whole body)
- `BE_CampaignsBrands/Manufacturers/Products/Districts_Insert`
- `BE_CampaignsDistricts_Delete`
- `BE_CampaignsManufacturersQuestions_Insert`
- `BE_CampaignsProducts_Insert`
- `MOB_Finish_UpdateVisitStatus` (counter)

Error-driven control flow (TRY insert, CATCH update or cascade) appears in SP-043 to SP-045, SP-056, SP-073 to SP-075, SP-079/080 and SP-083 to SP-086. Any error, not only the expected one, takes the alternative path.

**Race conditions:** P-UNIQ checks (32 procs) have no unique index on the name columns. Visit frequency numbering (SP-077/078) and the campaign visit frequency are race-prone.

**References to tables missing from the schema** (`coolersQuestions`, `coolersSurveys`, `visitStatus`). These 24 procedures fail at runtime:
- Used by backend: `BE_CoolerQuestion_{Delete,Insert,SelectAll,SelectByID,Update}`, `DeleteVisitStatus`, `InsertVisitStatus`, `SelectAllVisitStatus`, `ReviewVisit`, `UpdateVisitStatus` (also mobile).
- Used by SSRS: `rpt_CoolerMultiple`, `rpt_CoolerMultiple_Percent`, `rpt_CoolerMultiple_Table`, `rpt_CoolerYesNo`, `rpt_CoolerYesNoPercent`, `rpt_ShelvesPercentage`, `rpt_ShelvesPercentageChart`, `RPT_Log_Coolers_Normal`.
- UNUSED: `MOB_SelectCoolersQuestionsByManufacturer`, `MOB_SelectVisitsRemainingCounterByEmployee`, `MOB_SelectVisitsSummaryByOutletAndEmployee`, `MOB_WriteCoolersSurveys`, `SearchVisit`, `rpt_CoolersYesNoTable`.
- Verify against the live database (the tables may exist there but not in this schema project). If they are absent, these are dead features.

**Logic bugs found (decide fix vs parity):**
- `BE_Deal_SelectByUserId` (`@userId varchar` with no length = varchar(1)) and `BE_Execution_SelectbyUserId` (`nvarchar`, length 1). Ids are truncated to one character.
- `BE_Employee_SearchByRole` tests `AspNetUserRoles.RoleId = -1` instead of `@Role = -1`, and `@Role` is bigint while RoleId is nvarchar.
- `BE_Product_SearchByBrandID`: missing parentheses mean `@brandId = -1` returns all products without the `packs.isActive` filter.
- `RPT_LK_Districts_SelectAll` and `RPT_LK_packTypes_SelectAll`: AND/OR precedence, so with `-99` the other filters (city, or pack use with isActive) are partly ignored.
- `BE_Manufacturer_SelectByCampaignId` (UNUSED) returns industries.
- `BE_CustomerUser_Insert` returns the wrong row.
- `BE_Outlet_Search*`: `@RecordCount OUTPUT` is never assigned.
- `RPT_Employees_Followup` accepts `@campaignId` but does not filter by it.
- `RPT_Products_MustHave_*`: `@questionId` must be exactly two ids `"a,b"`. When `@productId = '-99'` the denominator is 1 (the count of split items), so percentages exceed 100%.
- `RPT_Manufacturer_Avilabilty_Chart` and `RPT_Products_Percent_Chart` contain mojibake literals `N'áÇ'` / `N'äÚã'` where `N'لا'` / `N'نعم'` were intended (a cp1256 vs cp1252 encoding issue). Comparisons against real answers never match. Verify the deployed definitions.
- SP-016 (deal uniqueness scope), SP-036 (name format, Arabic name overwritten), SP-057 (end time always stamped), SP-061 (over-broad delete), SP-086 (cooler answer overwrite), SP-052 (frequency always 1).

**Hard-coded ids** (keep them as named constants in reports and port code): survey ids 1-4, statusId 3/22/23, parameter ids (section 4), and SSRS log question ids (`RPT_Log_Manf_Survey` 23,26,33,35,36,39,72,73; `RPT_Log_SrvLvl_Survey` 70,74,76-79; `RPT_ProductsSurvey_Cold` 44,46,47; `RPT_ProductsSurvey_Warm` 42,43; shelf-share and shelf-face reports 42 and others; `RPT_Log_Coolers_Normal` 52,55,57).

**Server clock:** `GETDATE()` drives visit start and finish times, execution times and the mobile current-month work list. Decide `DateTime.Now` vs UTC deliberately, because the existing data is in server local time.

**Performance:** SP-036 rewrites the whole products table on each master-data edit. The `MOB_ProdSurv_*` cross joins and the report procedures (12-13 KB, many correlated sub-queries per row) should stay in the DB, with indexes reviewed.
