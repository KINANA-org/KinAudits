# 02 — Admin Master Data + Identity / Users

Business-rules catalogue for the legacy **Retail Audit** back office (ASP.NET Web Forms 4.5 + SQL Server stored procedures), area **Admin master data and identity/users**. It is written for the rewrite to .NET 10 / EF Core / Angular.

**Sources read:** every `.aspx` and `.aspx.cs` under `RetailAuditorSystem/Admin/` for the modules in scope: Brand, Chain, ChildCatgeory, ChoiceList, City, Classification, Customer, CustomerUser, District, Employee, Industry, Manufacturer, Outlet, OutletMain, Pack, PackType, PackUnit, Product, ProductsMain, ProductController.aspx, Controller.aspx, Questions, Region and Segment. Also read:

- `Account/*`, `App_Code/IdentityModels.cs`, `App_Code/ProductController.cs` (Web API), `App_Code/WebService.cs`, `App_Code/DataService.cs` and `Scripts/FieldsValidations.js`
- `Scripts/MyAngular.js` and `Scripts/CascadingDropDowns.js`
- `BrandController*.ascx`, `ManufacturerController*.ascx` and `ProductControlelr*.ascx`
- `Site.master` and `Client.master`
- all `Web.config` `<authorization>` blocks
- the `App_Code/RetailDataSet.xsd` TableAdapter→SP map, and `Excel/outletimport.aspx(.cs)`

Every stored procedure called was read in `database/legacy-schema/dbo/StoredProcedures`, and every table DDL in `../Tables`.

**Conventions used below**

- "Ar name" / "En name" means the Arabic name column (`xxxName`, `nvarchar`) and the English name column (`xxxNameEN`, `varchar`, so non-Unicode).
- "Standard Ar validation" (JS `FieldsValidations.js`) has three checks:
  1. The trimmed value is non-empty (`ValidateRequiredComponent`).
  2. It contains no `[a-zA-Z]` character (`ValidateArabicField`).
  3. Its first character is in `[ء-ي]` (`ValidateArabicFieldStart`).
- "Standard En validation" has three checks:
  1. The trimmed value is non-empty.
  2. It contains no `[ء-ي]` character (`ValidateEnglishField`).
  3. Its first character is in `[a-zA-Z]` (`ValidateEnglishFieldStart`).
- These validations are **client-side only**. A direct POST bypasses them.
- "Dup-check SP" means the SP does `THROW 50000` if another row has the same Ar name, then `THROW 60000` if another row has the same En name. The check runs on update too, excluding the row itself. The page catches `SqlException.Number` 50000/60000 and shows the SweetAlert messages `showArabicErrorMessage()` / `showEnglishErrorMessage()`. The comparison uses the database collation (case/accent sensitivity follows the DB default). **Inactive rows count as duplicates.**
- "Toggle" means the list-page activate/deactivate image buttons. Their names are inverted (see MD-008).
- Survey IDs (table `surveys`), as implied by the code:
  - 1 = Manufacturer survey
  - 2 = Cooler survey (always hidden from lists, but auto-merged into searches)
  - 3 = Brand survey
  - 4 = Product survey

---

## 1. Entity overview

| Entity (table) | Purpose | Key attributes / constraints |
|---|---|---|
| City (`cities`) | Governorate | Ar `nvarchar(50)`, En `varchar(50)`, isActive (default 1), remarks (no UI) |
| Region (`regions`) | Area within a city | FK cityId (no cascade); Ar/En 255; isActive |
| District (`districts`) | Sub-area within a region; outlets attach here | FK regionId; remarks; isActive |
| Industry (`industries`) | Top of the product taxonomy | Ar/En; remarks; isActive default 1 |
| Segment (`segments`) | Within an industry | FK industryId; `storedInCoolers` (default 0); isActive |
| Classification (`classifications`) | Within a segment | FK segmentId; self-FK parentClassificationId (unused, always NULL); isParentClassification (unused, NULL) |
| Category (`categories`) ("ChildCategory" in UI) | Within a classification. Products reference it | FK classificationId; `categoryShortName nvarchar(50) NOT NULL` (SP param `nvarchar(30)`) |
| Manufacturer (`manufacturers`) | Product maker | logoImgPath (always NULL); `isProvideCoolers` (default 0); isActive |
| Brand (`brands`) | Brand of a manufacturer in a segment | FK manufacturerId, FK segmentId (no cascade) |
| Pack use (`packUses`) | Reference list (single use / multi use) | Seeded; no admin UI |
| Pack type (`packTypes`) | e.g. can, bottle | Ar/En; remarks |
| Pack size unit (`packSizeUnits`) | e.g. ml, L, g | `sizeUnitNameEN varchar NOT NULL`, `sizeUnitLetters nvarchar(5) NOT NULL`, `sizeUnitLettersEN varchar(5) NOT NULL`, `unitValue bigint` |
| Pack (`packs`) | size + unit + use + type | `packSize float`, `roundedSize float NOT NULL`; **UNIQUE(packSize,sizeUnitId,packTypeId,packUseId)** |
| Pack↔Segment (`packsSegments`) | Pack availability per segment (legacy) | PK(segmentId,packId), cascade both |
| Product (`products`) | brand × category × pack | **UNIQUE(brandId,packId,categoryId)**; FK brand **ON DELETE CASCADE**; productName, productNameEN, productAlias |
| Chain (`chains`) | Retail chain | Ar/En; a sentinel row `chainId = -1` is hidden in search |
| Outlet type (`outletTypes`) | Seeded list (no admin UI) | |
| OutletType↔Segment (`outletTypesSegments`) | Default segments per outlet type | PK(outletTypeId,segmentId) |
| Outlet (`outlets`) | Retail store | FK district, outletType, chain (nullable, default -1), `creatorUserId` → AspNetUsers (NOT NULL); coord_Lat/Long float; grade nvarchar(20); creationDate default getdate() |
| Outlet↔Segment (`outletsSegments`) | Segments audited in an outlet | PK(outletId,segmentId), cascade both |
| Customer (`customers`) | Client company buying audits | Ar/En NOT NULL, contact info nullable |
| Customer user (`customerUsers`) | Client login profile | FK customerId (**cascade delete**), FK userSecId → AspNetUsers (no cascade), email NOT NULL |
| Employee (`employees`) | Internal staff (admins, auditors, supervisors) | FK userSecId → AspNetUsers (no cascade), self-FK supervisorId |
| Identity (`AspNetUsers`, `AspNetRoles` (+displayName, isActive), `AspNetUserRoles`) | Logins & roles | Roles used in code: **Admins**, **Client** |
| Choice list (`choiceLists`) / Choice (`choices`) | Answer options for multiple-choice questions | `isAppRecord` (system-owned); choices cascade on list delete; choiceOrder; choiceValue |
| Question (`questions`) | Survey question | FK choiceList (no cascade), questionType, answerFormat, self-FK dependQuestionId; isVisitLog, isAppRecord |
| Survey↔Question (`surveysQuestions`) | Which survey(s) a question belongs to | PK(surveyId,questionId); `isCoolerQuestion` |
| Report (`reports`), Report↔Question (`reportsQuestions`), Survey↔Report (`surveysReports`) | A default 1-question report is auto-created per question | cascade from question |
| Manufacturer/Brand/Product question flags (`manufacturersQuestions`, `brandsQuestions`, `productsQuestions`, `coolersQuestions`) | Per-object enablement of survey questions | UNIQUE(questionId, objectId); cascade from object and question |

### Relationship diagram (text)

```
Geography
  City 1──* Region 1──* District 1──* Outlet *──1 OutletType *──* Segment (outletTypesSegments: default segments)
                                       │  └──*  Segment (outletsSegments)
                                       ├──0..1 Chain
                                       └──1 AspNetUsers (creatorUserId)

Product taxonomy
  Industry 1──* Segment 1──* Classification 1──* Category
                   │
                   └──* Brand *──1 Manufacturer
  Product = Brand(1, cascade delete) × Category(1) × Pack(1)      [unique triple]
  Pack = packSize × PackSizeUnit × PackUse × PackType            [unique quadruple]
  Pack *──* Segment (packsSegments, legacy)

Survey configuration
  ChoiceList 1──* Choice
  Question *──0..1 ChoiceList ; Question *──0..1 Question (dependQuestionId)
  Question *──* Survey (surveysQuestions: 1 Manufacturer, 2 Cooler, 3 Brand, 4 Product)
  Question 1──1 default Report (reports + reportsQuestions + surveysReports)
  Manufacturer *──* Question (manufacturersQuestions.isActive)   [surveys 1 & 2]
  Brand        *──* Question (brandsQuestions.isActive)          [survey 3]
  Product      *──* Question (productsQuestions.isActive)        [survey 4]

Identity
  AspNetUsers 1──0..1 Employee        (userSecId)  ── roles via AspNetUserRoles (Admins, …)
  AspNetUsers 1──0..1 CustomerUser    (userSecId)  ── role "Client"
  Customer 1──* CustomerUser (cascade delete)
  Customer 1──* Deal (other area)
```

---

## 2. Business rules

### 2.0 Cross-cutting (apply to every list/add/update page unless an entity rule overrides)

| ID | Rule (precise, testable) | Legacy source | Data touched |
|---|---|---|---|
| MD-001 | The whole `/Admin/*` path is accessible only to authenticated users in role **Admins**. Everyone else is denied (`<allow roles="Admins"/><deny users="*"/>`). | `Admin/Web.config:7` | — |
| MD-002 | The admin menu (Site.master) renders only if `User.IsInRole("Admins")`. Otherwise the master page JS-redirects to the login page. | `Site.master` | — |
| MD-003 | Every list page has a free-text search box and a status dropdown: `-1` = All (**default selected**), `1` = Active, `0` = Inactive. | e.g. `City/Cities.aspx:43` | — |
| MD-004 | Status −1 calls `BE_<X>_SearchAll` (no isActive filter). Any other value calls `BE_<X>_Search(..., isActive)`, where isActive = (value == "1"). | e.g. `City/Cities.aspx.cs:48-50` | — |
| MD-005 | Text search is a `LIKE '%text%'` match on the Ar name **OR** the En name (entity-specific extra columns are listed per entity). A NULL text means no filter. When the page passes `""`, the filter matches everything. | `BE_City_Search` etc. | — |
| MD-006 | List grids page at **20 rows**. Empty result text: "لا يوجد بيانات للعرض". Only the Ar name column is visible; the En column is bound but hidden. | all list `.aspx` | — |
| MD-007 | Inactive rows are rendered with CSS class `DeactivatedGray` (RowDataBound). | e.g. `Questions/Questions.aspx.cs:71-75` | — |
| MD-008 | Toggle semantics are **inverted by name**. The button with CommandName "Activate" is visible when the row **is active** (green tag). It asks confirm "هل انت متأكد من تجميد …؟" (freeze) and calls `ActivateDeactivate(id, false)`. The button "Deactivate" is visible when the row is **inactive** and calls `(id, true)` with no confirmation. Net behaviour: a confirmed **freeze** for active rows and an unconfirmed **unfreeze** for inactive rows. Outlets swap the command names but keep the same net effect. | e.g. `City/Cities.aspx.cs:78,87`; `Outlet/Outlets.aspx.cs:227,235` | `<table>.isActive` |
| MD-009 | Activate/deactivate only flips `isActive` on that row. **Nothing cascades** to children (e.g. deactivating a City leaves its Regions/Districts/Outlets active). | all `BE_*_ActivateDeactivate` SPs | isActive |
| MD-010 | Delete asks confirm "هل انت متأكد من الحذف?" and then **hard-deletes** the row (`DELETE`). If SQL raises (an FK violation because the row is referenced), the page shows `showErrorMessage()`: "تعذر حذف هذا البيان نظرا لارتباطه بعمليات اخري". There is no soft delete. | e.g. `Chain/Chains.aspx.cs:59-63` | row |
| MD-011 | Whether a delete succeeds is decided purely by DB FKs. Non-cascading FKs block it; cascading FKs silently remove dependants (see per-entity rules). | Tables DDL | — |
| MD-012 | The Edit icon (CommandName "Select") redirects to `UpdateX.aspx?XId=<id>`. The Reset icon redirects to the same list URL (clears filters). The Add button redirects to `AddX.aspx`. The Cancel button on add/update redirects to the list. | all list pages | — |
| MD-013 | **Add always creates the row active** (`isActive = true` literal or table default 1). The UI exposes no isActive field on Add pages. | all Add pages | isActive |
| MD-014 | Update pages show an "مفعل" (isActive) checkbox pre-filled from the DB, except where an entity rule says the value is forced. | all Update pages | isActive |
| MD-015 | Ar/En names are required on every master entity that has both, with Standard Ar/En validation on Add and Update. **Exceptions:** UpdateCity (MD-024), PackUnit (MD-150) and Product pages (MD-106). | `*.aspx` `userValid()` | — |
| MD-016 | Most Add/Update pages `Trim()` names before saving. Exceptions that store untrimmed values: AddRegion, Add/UpdateDistrict, Industry remarks, Category short name, Outlet fields, Customer-user full name on update. | see entity rules | names |
| MD-017 | Name uniqueness is **global per entity** (not scoped to the parent), across active and inactive rows, separately for Ar and En. Outlets are the exception: unique **per district** (MD-161). Products, Packs, Customers, Choice lists and Questions have no SP name check. | dup-check SPs | names |
| MD-018 | Remarks fields are free text (`textarea`), stored in `remarks nvarchar(255)` with no validation. Longer input is truncated or fails (no UI max length). | Add/Update pages | remarks |
| MD-019 | Dropdowns are bound from `*_SelectAll`, which returns **active and inactive** rows, unless the cascade SP filters on active (see MD-270+). | e.g. `Region/AddRegion.aspx.cs:15` | — |
| MD-020 | The Add button is not disabled during the post. Double-submit protection exists only on Customer (button hidden on click) and AddBrand (`btn_add.Enabled=false`). | AddCustomer, AddBrand | — |

### 2.1 City (المحافظات)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-021 | AddCity: Ar and En are required with Standard Ar/En validation. It inserts `(Ar.Trim(), En.Trim(), isActive=true)`. | `City/AddCity.aspx.cs:19` | cities |
| MD-022 | City Ar name is max 50 chars and En max 50 (column size). No UI max length is set, so longer values fail or truncate at the SP parameter. | `Tables/cities.sql`, `BE_City_Insert` | cities |
| MD-023 | Dup-check: no two cities share an Ar name (50000) or an En name (60000), checked in that order. | `BE_City_Insert`, `BE_City_Update` | cities |
| MD-024 | UpdateCity only checks that the Ar name is non-empty. It does **not** apply the Ar-letters/En-letters/En-required checks. It saves Ar/En trimmed plus isActive. | `City/UpdateCity.aspx(.cs):43` | cities |
| MD-025 | City list: text (Ar/En) + status. Delete is blocked when the city has any region (FK regions.cityId). | `City/Cities.aspx.cs:48-61` | cities |
| MD-026 | City remarks exist in the table but are not exposed. | `Tables/cities.sql` | — |

### 2.2 Region (الأحياء)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-030 | AddRegion: City (dropdown of **all** cities incl. inactive) is required, Ar/En use Standard validation, and the row is inserted active. Names are **not trimmed** on Add. | `Region/AddRegion.aspx.cs:15,30` | regions |
| MD-031 | UpdateRegion: City, Ar, En and isActive are editable. Names are trimmed. | `Region/UpdateRegion.aspx.cs:50` | regions |
| MD-032 | Region names are unique **globally**, not per city (Ar → 50000, En → 60000). | `BE_Region_Insert/Update` | regions |
| MD-033 | Region list filters: City (−1 = all) + text (Ar/En) + status. Columns: city name, region name. | `Region/Regions.aspx.cs:57-59`, `BE_Region_Search` | — |
| MD-034 | Region delete is blocked if any district references it. | FK districts.regionId | — |

### 2.3 District (المناطق)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-040 | Add/UpdateDistrict: City → Region cascading dropdowns (WebService `BindCity` = all cities; `BindRegion` = **active** regions of the city). City and Region are required. Ar/En use Standard validation. Remarks are optional. **Names are not trimmed**. | `District/AddDistrict.aspx.cs:22`, `UpdateDistrict.aspx.cs:62` | districts |
| MD-041 | District names are unique globally (Ar 50000, En 60000). | `BE_District_Insert/Update` | districts |
| MD-042 | UpdateDistrict pre-selects city/region from `BE_Region_SelectByID(district.regionId)`. | `UpdateDistrict.aspx.cs:31` | — |
| MD-043 | District list filter passes **only regionId** (+ text + status). A selected city with no region is ignored, so the city filter alone has no effect. Columns: district, region, city. | `District/Districts.aspx.cs:58-61` | — |
| MD-044 | District delete is blocked by outlets, campaignsDistricts and tempOutlets. It sets NULL on executionReportsInstances.districtId. | Tables DDL | — |

### 2.4 Industry (المجالات)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-050 | AddIndustry: Ar/En use Standard validation. Insert `(Ar.Trim, En.Trim, remarks)`. isActive comes from the **table default (1)**, since the SP has no isActive parameter. | `Industry/AddIndustry.aspx.cs:20`, `BE_Industry_Insert` | industries |
| MD-051 | UpdateIndustry saves Ar.Trim, En.Trim, remarks and isActive. | `UpdateIndustry.aspx.cs:46` | industries |
| MD-052 | Industry names are unique globally. | `BE_Industry_Insert/Update` | industries |
| MD-053 | Industry delete is blocked if any segment references it. It sets NULL on reportSets.industryId. | FK | — |
| MD-054 | The Industry/Segment pages link to `../ParentCategory/Categories.aspx`, which does not exist (dead link). | `Industry/*.aspx` | — |

### 2.5 Segment (القطاعات)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-060 | AddSegment: Industry is required (dropdown of all industries). Ar/En use Standard validation. Insert `(Ar.Trim, En.Trim, industryId, storedInCoolers = **true**, remarks)`. The 4th argument is `storedInCoolers`, **not** isActive, so every new segment is "stored in coolers" and the `chk_isStoredInCoolers` checkbox is ignored. isActive comes from the table default 1. | `Segment/AddSegment.aspx.cs:30`, `BE_Segment_Insert` | segments |
| MD-061 | UpdateSegment always writes `storedInCoolers = true` (literal) plus Ar, En, industry, isActive and remarks. | `UpdateSegment.aspx.cs:65` | segments |
| MD-062 | Segment names are unique globally. | `BE_Segment_Insert/Update` | segments |
| MD-063 | Segment list: industry (−1 all) + text + status. The "stored in coolers" filter control is ignored (NULL is passed). | `Segment/Segments.aspx.cs:77-79` | — |
| MD-064 | Segment delete is blocked by classifications, brands and outletTypesSegments. It **cascades** to packsSegments and outletsSegments, and sets NULL on reportSets. | FKs | — |
| MD-065 | Cascading dropdowns (WebService `BindSegment`) list only **active** segments of the chosen industry. | `WebService.cs BindSegment` → `BE_Segment_Search(ind,null,null,true)` | — |

### 2.6 Classification (التصنيفات)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-070 | Add/UpdateClassification: Industry → Segment cascade, both required. Ar/En use Standard validation. Saved with `parentClassificationId = NULL` and `isParentClassification = NULL` (hierarchy unused). | `Classification/AddClassification.aspx.cs:22`, `UpdateClassification.aspx.cs:53` | classifications |
| MD-071 | Classification names are unique globally. | `BE_Classifications_Insert/Update` | classifications |
| MD-072 | Classification list: text + segment (NULL = all) + status. | `classifications.aspx.cs:96-98` | — |
| MD-073 | `BindClassification` (cascade for Category pages) lists only **active** classifications of a segment. | `BE_Classifications_SearchBySegment` | — |
| MD-074 | Classification delete is blocked by categories and child classifications. It sets NULL on reportSets. | FKs | — |

### 2.7 Category ("ChildCategory", الفئات)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-080 | Add/UpdateChildCategory: Industry → Segment → Classification cascade; all three are required. Ar/En use Standard validation. Short name is entered untrimmed. | `ChildCatgeory/AddChildCategory.aspx.cs:37`, `UpdateChildCategory.aspx.cs:77` | categories |
| MD-081 | A category is stored with **classificationId only**. The segmentId and parentCategoryId arguments are accepted by the SP and **discarded**, so a category's segment/industry is always derived via its classification. | `BE_Category_Insert/Update` | categories |
| MD-082 | On Add, the Ar name and short name inputs have MaxLength 45 (not on Update). The SP truncates the short name to **30** characters (`@categoryShortName nvarchar(30)`); the column allows 50. | `AddChildCategory.aspx`, `BE_Category_Insert` | categoryShortName |
| MD-083 | Category names are unique globally (Ar 50000 / En 60000). | `BE_Category_Insert/Update` | categories |
| MD-084 | **Updating any category regenerates the names of ALL products** in the database (`EXEC BE_Product_UpdateNames`). See MD-112. | `BE_Category_Update` | products |
| MD-085 | Category list: industry, segment, classification, text, status. Columns: name, segment, industry. | `ChildCategories.aspx.cs:70-72` | — |
| MD-086 | The category cascade (`BindCategory`/`BindSubCategories` → `BE_Category_SearchBySegment(-1, seg, null, null)`) lists **active and inactive** categories of the segment. | `WebService.cs`, `ProductController.BindCategory` | — |
| MD-087 | Category delete is blocked by products. It cascades categoriesGroupings and sets NULL on reportSets. | FKs | — |

### 2.8 Manufacturer (المصنعين) — menu entry "المنتجات"

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-090 | AddManufacturer: Ar/En use Standard validation. Insert `(Ar.Trim, En.Trim, logoPath=NULL, isProvideCoolers=false, isActive=true, remarks)`. | `Manufacturer/AddManufacturer.aspx.cs:19` | manufacturers |
| MD-091 | Manufacturer names are unique globally. | `BE_Manufacturer_Insert/Update` | manufacturers |
| MD-092 | **On insert, the manufacturer automatically gets one `manufacturersQuestions` row for every question in survey 1** (Manufacturer survey), with isActive = table default 1. | `BE_Manufacturer_Insert` cursor | manufacturersQuestions |
| MD-093 | Intended rule: if `isProvideCoolers = 1`, also attach every question of survey 2 (Cooler survey). The SP's `IF` guards only the `DECLARE CURSOR`, and the whole body is wrapped in `TRY…CATCH` with an empty CATCH. With isProvideCoolers = 0 (always, from the UI) the second `OPEN` fails and is **silently swallowed**. Any other insert failure after the manufacturer row is also swallowed (no transaction). | `BE_Manufacturer_Insert` | manufacturersQuestions |
| MD-094 | UpdateManufacturer saves Ar, En, isProvideCoolers (from a **hidden** checkbox pre-filled from the DB, so it is effectively preserved), isActive and remarks. It **always sets logoImgPath = NULL**. The "logo path" textbox is displayed but ignored. | `UpdateManufacturer.aspx.cs:56` | manufacturers |
| MD-095 | Manufacturer list: text + status. The "provide coolers" filter dropdown is hidden/ignored. | `Manufacturers.aspx.cs:57-59` | — |
| MD-096 | Manufacturer delete is blocked by brands and campaignsManufacturers. It cascades manufacturersQuestions, but campaignsManufacturersQuestions/manufacturersSurveys referencing those rows block it. | FKs | — |
| MD-097 | Navigation tabs link Manufacturers ↔ Brands (`Manufacturers.aspx`/`Brands.aspx` header). | `Manufacturers.aspx:5-6` | — |

### 2.9 Brand (الأسماء التجارية)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-100 | AddBrand: Ar/En use Standard validation. Manufacturer is required (JS). Industry → Segment cascade: Segment is **not validated** client-side, and an empty segment crashes the server (`Convert.ToInt32("")`). | `Brand/AddBrand.aspx` `userValid`, `.cs:34-35` | brands |
| MD-101 | Brand insert: `BE_Brand_Insert(Ar.Trim, En.Trim, manufacturerId, true, remarks, segmentId, OUT brandId)`. Names are unique **globally** (not per manufacturer). | `AddBrand.aspx.cs:39`, `BE_Brand_Insert` | brands |
| MD-102 | **On insert, the brand automatically gets a `brandsQuestions` row for every question in survey 3** (Brand survey). | `BE_Brand_Insert` cursor | brandsQuestions |
| MD-103 | The output brandId is re-read as the brand with the same Ar name, the same manufacturer and isActive = 1. | `BE_Brand_Insert` last line | — |
| MD-104 | AddBrand has an inline "products" grid. Each row picks **Category** (active+inactive categories of the chosen segment), **Pack use → Pack type → Size unit → Pack size** (cascades limited to *active packs*). The pack is resolved with `BE_Pack_Search(size, use, unit, type, isActive=true).Rows[0]`. The same (category, pack) pair cannot be added twice to the grid (checked in ViewState). | `AddBrand.aspx.cs:140-200` | (ViewState) |
| MD-105 | On Save, after the brand is inserted, one **product** is inserted for each grid row: `Product.Insert(packId, categoryId, brandId, name, "", true, brandRemarks)`. | `AddBrand.aspx.cs:42-53` | products |
| MD-106 | Auto product Ar name, composed at the time of creation (UI): `brandAr + " " + categoryName + " " + packSize + " " + sizeUnitName + " " + packTypeName` (single spaces, display texts of the grid cells). There is no user-entered product name. | `AddBrand.aspx.cs:51`; `MyAngular.js` (same formula) | products.productName |
| MD-107 | Product En name is always computed by the SP: `brandNameEN + ' ' + categoryNameEN + ' ' + CAST(packSize) + ' ' + sizeUnitLettersEN + ' ' + packTypeNameEN`. The value passed by the caller is ignored. If any part is NULL the whole En name becomes NULL. | `BE_Product_Insert`, `BE_Product_API_Insert`, `BE_Product_Update` | products.productNameEN |
| MD-108 | Brand + products creation is **not transactional**. If a product insert fails (e.g. the UNIQUE brand/pack/category constraint), the brand and earlier products stay. No message is shown (only 50000/60000 are handled) and the Add button stays disabled. | `AddBrand.aspx.cs:30-70` | brands, products |
| MD-109 | updateBrand.aspx (the live edit page): Manufacturer, Industry and Segment are required. Saves `BE_Brand_Update(Ar.Trim, En.Trim, manufacturerId, isActive, remarks, segmentId, id)`. | `Brand/updateBrand.aspx.cs:69` | brands |
| MD-110 | Changing a brand's segment does **not** re-validate its products' categories (categories of another segment remain linked). | `BE_Brand_Update` | — |
| MD-111 | **Updating any brand regenerates the names of ALL products** (`EXEC BE_Product_UpdateNames`). | `BE_Brand_Update` | products |
| MD-112 | `BE_Product_UpdateNames` (called by Brand, Category, Pack, PackType and PackSizeUnit updates) overwrites every product as follows: <br>- `productName = brandName + ' - ' + categoryName + ' ' + packSize + sizeUnitLetters + ' ' + packTypeName` <br>- `productNameEN = brandNameEN + ' - ' + categoryNameEN + ' ' + packSize + sizeUnitLettersEN + ' ' + packTypeNameEN` <br>- `productAlias = brandNameEN + ' - ' + packSize + sizeUnitLettersEN` <br>This format (" - ", unit **letters**, no space before the unit) **differs** from the creation-time format in MD-106. | `BE_Product_UpdateNames` | products |
| MD-113 | Brand list filters: manufacturer (all), segment (cascade), text (Ar/En), status. Columns: brand, manufacturer. | `Brand/Brands.aspx.cs:64-66` | — |
| MD-114 | **Deleting a brand cascades** to all its products (FK ON DELETE CASCADE), and through them to productsQuestions, productsGroupings and brandsQuestions. It is blocked only if campaignsBrands, campaignsProducts or survey answers reference them. | FK products_brands, brandsQuestions_brands | brands, products |
| MD-115 | `UpdateBrand_old.aspx` is unreferenced (the only match is the file itself), so it is not in scope. | grep | — |

### 2.10 Product (managed inside updateBrand.aspx via AngularJS + Web API)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-120 | updateBrand.aspx shows the brand's products in an Angular grid. Data comes from `GET api/Product/GetProductByBrandId/{brandId}` → `BE_Product_SearchByBrandID`. | `ProductController.cs:31-34`, `MyAngular.js` | — |
| MD-121 | Client-side grid filters: category, pack use (radio "single use"/"multi use"), pack type, unit, size, status. | `MyAngular.js` | — |
| MD-122 | Add product (Angular): category + use → type → unit → size cascades (`CascadePackType/Unit/Size`, active packs only). The name is composed client-side as in MD-106. The server resolves the pack via `BE_Pack_Search(size, use, unit, type, true).Rows[0]` and calls `BE_Product_API_Insert(packId, categoryId, brandId, name, "", true, "")`. It returns the new productId. Any SQL error returns HTTP 417 and the UI shows the duplicate-product message. | `ProductController.cs:192-233` | products |
| MD-123 | A product (brand, pack, category) triple is unique (DB constraint `UNQ_products_properties`). This is the only duplicate guard on insert. | `Tables/products.sql:15` | products |
| MD-124 | **On product insert, a `productsQuestions` row is auto-created for every question of survey 4** (Product survey). | `BE_Product_Insert`, `BE_Product_API_Insert` | productsQuestions |
| MD-125 | Update product (Angular): re-resolves the pack and calls `Product.Update(packId, categoryId, brandId, name, "", isActive=**true**, remarks="", id)`. **Editing a product always re-activates it and clears its remarks.** The SP rejects a duplicate Ar product name (50000) across all products. | `ProductController.cs:330-360`, `BE_Product_Update` | products |
| MD-126 | Activate/Deactivate product via API: `ActivateProduct` → isActive=1, `DeactivateProduct` → isActive=0 (not inverted). Delete product → `BE_Product_Delete`. On failure (referenced by campaignsProducts/survey answers) it returns HTTP 417. | `ProductController.cs:157-188` | products |
| MD-127 | Pack size values are parsed with `Int32.Parse` in the API (and `Convert.ToInt32` in AddBrand). **Packs with a fractional size (e.g. 0.5 L) cannot be used to create or update products.** `BE_Pack_Search @packSize` is `bigint` too. | `ProductController.cs:201,337`; `AddBrand.aspx.cs:144`; `BE_Pack_Search` | — |
| MD-128 | `BE_Product_SearchByBrandID` WHERE clause is `@brandId=-1 OR products.brandId=@brandId AND packs.isActive=1`. For a specific brand, products whose pack is inactive are hidden. | SP | — |
| MD-129 | `BE_Product_Search` (used by ProductsQuestions) always excludes products whose pack is inactive. | SP | — |
| MD-130 | The `/Admin/Product/*` pages (Products, AddProduct, UpdateProduct) are **orphaned and non-functional**. They are not linked from any menu. <br>- Products.aspx never binds a data source. <br>- AddProduct inserts one product per row of the segment's *all active packs* (the selection checkbox is commented out). <br>- UpdateProduct's "Edit" **inserts** new products instead of updating. <br>Do not migrate their behaviour. | `Product/*.aspx.cs` | — |

### 2.11 Pack, Pack type, Pack size unit, Pack use (العبوات / انواع التعبئة / وحدات التعبئة)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-140 | AddPack: Size (required, `^[0-9]+([,.][0-9]+)?$`), Unit, Use and Type (all required). The Industry/Segment dropdowns on the page are unused. | `Pack/AddPack.aspx(.cs)` | packs |
| MD-141 | **roundedSize = packSize × packSizeUnit.unitValue** (computed server-side on Add and Update). The "rounded size" input box is ignored. | `AddPack.aspx.cs:63-66`; `UpdatePack.aspx.cs:74` | packs.roundedSize |
| MD-142 | A pack is unique on (packSize, unit, type, use) (DB UNIQUE). `BE_Pack_Insert` catches *any* error and returns −1. The page then shows "لقد تم اضافة هذه العبوة من قبل" (pack already added). | `BE_Pack_Insert`, `AddPack.aspx.cs:72-82` | packs |
| MD-143 | UpdatePack saves size, unit, use, type, recomputed roundedSize, remarks and isActive. There is no duplicate handling (a UNIQUE violation is an unhandled exception). **Updating any pack regenerates all product names** (MD-112). | `UpdatePack.aspx.cs`, `BE_Pack_Update` | packs, products |
| MD-144 | Pack list filters: unit, use, type, status (size is always −1). Ordered by sizeUnitId, packTypeId. | `Packs.aspx.cs:121-123`, `BE_Pack_Search` | — |
| MD-145 | Pack delete is blocked by products and reportSets(packUseId only). It cascades packsSegments. | FKs | — |
| MD-146 | Product-side pack cascades show only **active packs**. <br>- types: `BE_PackType_Search(use)` <br>- units: `BE_PackSizeUnit_Search(type,use)` <br>- sizes: `BE_Pack_Search(-1,use,unit,type,true)` | SPs | — |
| MD-147 | AddPackType: Ar/En required. Insert `(Ar.Trim, En.Trim, true, remarks)`. Names are unique globally (50000/60000). UpdatePackType saves Ar, En, isActive and remarks, and **regenerates all product names**. | `PackType/*.aspx.cs`, `BE_PackType_*` | packTypes, products |
| MD-148 | UpdatePackType loads the row via `BE_PackType_SelectByID`, which filters `isActive = 1`. **Opening an inactive pack type for edit crashes** (Rows[0] on an empty table). | `UpdatePackType.aspx.cs:15-17`, SP | — |
| MD-149 | PackType list: SelectAll on load; search by name (Ar/En). There is no status filter. Delete is blocked by packs. | `PackType/PackType.aspx.cs` | — |
| MD-150 | AddPackUnit / UpdatePackUnit: Name is required. unitValue is required and an integer (`^[0-9]+$`, `Convert.ToInt32`). Both pages call the SP with `sizeUnitNameEN = sizeUnitLetters = sizeUnitLettersEN = NULL`. Those columns are **NOT NULL**, so **every add/update of a pack unit fails** with SQL error 515. That error is not 50000/60000, so it is swallowed with no message. **Effective rule: pack units cannot be maintained from the UI**, and the unit letters used in product names (MD-107/112) come only from seed data. | `PackUnit/AddPackUnit.aspx.cs:26`, `UpdatePackUnit.aspx.cs:34`, `Tables/packSizeUnits.sql` | packSizeUnits |
| MD-151 | Intended pack-unit rule (from the SP): Ar and En names are unique (50000/60000). An update **regenerates all product names**. | `BE_PackSizeUnit_Insert/Update` | — |
| MD-152 | PackUnit list: columns name and unitValue; search by name (Ar/En); toggle; delete (blocked by packs). | `PackUnit/PackUnit.aspx.cs:33-73` | — |
| MD-153 | Pack uses (`packUses`) and their IDs are seed data with no admin UI. The Angular filter hard-codes the labels "single use"/"multi use". | `BE_PackUse_Select`, `MyAngular.js` | — |

### 2.12 Chain (السلاسل)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-155 | AddChain: Ar/En use Standard validation. Insert `(Ar.Trim, En.Trim, true, remarks.Trim)`. UpdateChain saves Ar.Trim, En.Trim, isActive and remarks (untrimmed). | `Chain/AddChain.aspx.cs:19`, `UpdateChain.aspx.cs:44` | chains |
| MD-156 | Chain names are unique globally. | `BE_Chain_Insert/Update` | chains |
| MD-157 | Chain search (SearchAll and Search) **excludes chainId = −1** (sentinel "no chain" row). | `BE_Chain_Search(All)` | — |
| MD-158 | `BE_Chains_GetById` returns **virtual chains** used by reports: −88 = "حصري / Modern Trade Chains", −77 = "بدون سلسله / Outlets (chains are not included)". | SP | — |
| MD-159 | Chain delete is blocked by outlets/tempOutlets. It sets NULL on reportSets.chainId. | FKs | — |

### 2.13 Outlet (منافذ التجزئة)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-160 | AddOutlet required fields: outlet type, Ar name and En name (Standard validation), City → Region → District (cascade, all required) and address. Optional: chain (empty → NULL), tel, fax, contact person/tel/email (none validated), remarks. | `Outlet/AddOutlet.aspx(.cs):50-74` | outlets |
| MD-161 | Outlet names are unique **within a district** only: same Ar name in the same district → 50000, same En name in the same district → 60000. The same name may exist in other districts. | `BE_Outlet_Insert/Update` | outlets |
| MD-162 | Coordinates: X → `coord_Lat`, Y → `coord_Long`. An empty value is stored as **−1** (sentinel for "unknown"). Values are parsed with `Convert.ToInt32`, so **decimal GPS coordinates are rejected (exception)**. Update displays −1 as blank. | `AddOutlet.aspx.cs:50-58`; `UpdateOutlet.aspx.cs:27-37,108-109` | coord_Lat/Long |
| MD-163 | Grade: the dropdown (A–D) is hidden. The default first item is saved, so every outlet gets grade "a"/"A" unless changed by import. | `AddOutlet.aspx` | grade |
| MD-164 | Image: an optional upload is saved to `~/Images/<original client filename>` (overwrites any same-named file). The **absolute server path** is stored in `outletImagePath`. There is no type or size check. On Update the path is a free-text box. | `AddOutlet.aspx.cs:60-65,172` | outletImagePath |
| MD-165 | `creatorUserId` is hard-coded to the GUID `4ed2e9f4-ed1d-4c16-a9d4-4722838c6d34` on Add **and overwritten with it on Update** (it is not the logged-in user). There is a FK to AspNetUsers, so that user must exist. | `AddOutlet.aspx.cs:72`, `UpdateOutlet.aspx.cs:124` | creatorUserId |
| MD-166 | creationDate = DB default `getdate()` at insert (not editable). | `Tables/outlets.sql:21` | creationDate |
| MD-167 | On Add, after the outlet is inserted, an `outletsSegments` row is inserted for **each segment currently configured for the selected outlet type** (`BE_OutletTypeSegments_Search(outletTypeId)`). Duplicates are ignored (the SP returns the existing id). | `AddOutlet.aspx.cs:76-80`, `BE_OutletSegment_Insert` | outletsSegments |
| MD-168 | The AddOutlet segment grid **edits the outlet-type configuration**, not just this outlet. "Add" inserts `outletTypesSegments(type, segment)` (−1 = added, shows "Added successfully"; otherwise "already exists"). "Delete" removes that type↔segment link for **all future outlets of that type**. | `AddOutlet.aspx.cs:120-151`, `BE_OutletTypeSegment_*` | outletTypesSegments |
| MD-169 | UpdateOutlet saves all fields but **forces isActive = true** (the checkbox is ignored), and it does not change outlet segments. | `UpdateOutlet.aspx.cs:124-126` | outlets |
| MD-170 | Outlet list filters: creation date from/to (`dd/MM/yyyy`, masked; inclusive, by date part; either bound optional), outlet type, chain, city/region/district, text (Ar/En), status. Columns include creation date and outlet type. | `Outlet/Outlets.aspx.cs:150-190`, `BE_Outlet_Search` | — |
| MD-171 | The last search result is cached in `Session["latestDate"]`. `Outlets.aspx?OutletId=-1` re-displays the cached result. | `Outlets.aspx.cs:14-21,200` | session |
| MD-172 | Outlet delete cascades outletsSegments/outletsGroupings. It is blocked by visits and sets NULL on reportSets. | FKs | — |
| MD-173 | `BE_Outlet_SelectAll` inner-joins chains, so outlets without a chain are omitted wherever SelectAll is used. | SP | — |
| MD-174 | **Excel outlet import** (`Excel/outletimport.aspx`) has columns Chain, Name, NameEN, Address, Type, Tel, Fax, Contact, ContactTel, ContactEmail, District, Grade, Remarks. Name, Type and District are required. Chain, type and district are looked up **by exact Ar name** (`RPT_Chains_GetByChainName`, `RPT_OutletTypes_GetByTypeName`, `RPT_Districts_GetByDistrictName`). A row is rejected if (outletName, districtId) already exists (`RPT_Outlets_Check_ByOutletNameDistrictId`). **There is no En-name check.** | `Excel/outletimport.aspx.cs:100-200` | outlets |
| MD-175 | Imported outlets: creatorUserId = **current user**, isActive = 1, creationDate = `DateTime.Now.ToString("MM/dd/yyyy hh:mm:ss")` (12-hour, no AM/PM), and no coordinates/segments. Insert via `RPT_Outlet_Insert_Batch`. Failed rows are written to `Outlets_Issues_<ddMMyyyyHHmmss>.xlsx` and offered for download. The uploaded file is saved under `~/Excel/` with its client filename. | `outletimport.aspx.cs:150-250` | outlets |
| MD-176 | OutletMain.aspx is an unlinked tab page that hosts Outlets.aspx and Chains.aspx in iframes (no logic). | `Admin/OutletMain.aspx` | — |

### 2.14 Customer (العملاء)

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-180 | AddCustomer: Ar/En are required (Standard validation). **Contact-person email is required** and must match the email regex. Address, tel, email, fax, contact name and contact tel are optional: an empty trimmed value is stored as NULL. Remarks: empty → NULL. Logo = NULL. isActive = true. | `Customer/AddCustomer.aspx.cs:20-33` | customers |
| MD-181 | **Customer names have no uniqueness check** (none in the SP, no constraint). | `BE_Customer_Insert` | customers |
| MD-182 | The Add button hides itself on click (double-submit guard). | `AddCustomer.aspx` | — |
| MD-183 | UpdateCustomer uses the same validation as Add. It **always saves isActive = true** (ignores CB_isActive) and logo = NULL. | `UpdateCustomer.aspx.cs:65` | customers |
| MD-184 | UpdateCustomer stores the id in `ViewState["customerid"]` but reads `ViewState["CustomerID"]`. ViewState keys are case-sensitive, so the id is 0 and **the update affects no row** (silent no-op). | `UpdateCustomer.aspx.cs:22,50` | — |
| MD-185 | Customer search: text matches customerName, customerNameEN **or contactPerson**, plus status. | `BE_Customer_Search(All)` | — |
| MD-186 | Deleting a customer **cascades** to its customerUsers (FK ON DELETE CASCADE) but leaves their AspNetUsers. It is blocked if the customer has deals. | FKs | customers, customerUsers |
| MD-187 | Customer ↔ CustomerUser tabs share a header. | `Customer/Customers.aspx:7-8` | — |

### 2.15 Customer user (مستخدمين العملاء) — client logins

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-190 | AddCustomerUser required fields: <br>- customer (dropdown of all customers) <br>- username, regex `^[a-zA-Z0-9_-]{3,15}$` <br>- password, regex `^(?=.*\d).{6,12}$` **and** `[^\s]{6,12}` (6–12 chars, at least one digit, no whitespace) <br>- confirm password (must equal) <br>- full name <br>- mobile 1, `^\d{10,11}$`, MaxLength 11 <br>- email (regex) <br>Optional: mobile 2 (same format), job title, remarks (empty → NULL). | `CustomerUser/AddCustomerUser.aspx(.cs)` | — |
| MD-191 | The username must not already exist (`UserManager.FindByName` server validator). | `AddCustomerUser.aspx.cs:78-84` | AspNetUsers |
| MD-192 | On save: (1) create the ASP.NET Identity user, (2) insert the `customerUsers` row with `userSecId = Identity Id` and isActive = true, (3) add role **"Client"**. If Identity creation fails, nothing is shown (silent). The steps are not transactional. | `AddCustomerUser.aspx.cs:36-62` | AspNetUsers, customerUsers, AspNetUserRoles |
| MD-193 | Identity 2.1 defaults apply because no validators are configured: <br>- username allowed characters are alphanumerics, `@`, `_` and `.` only, so a username containing "-" passes the page regex but **fails Identity** <br>- usernames are unique <br>- password minimum length is 6 | `App_Code/IdentityModels.cs:24-27` | — |
| MD-194 | UpdateCustomerUser: the username is read-only. A server validator requires `FindByName(username).Id == stored userSecId`. Editable fields: customer, full name, mobiles, email, job (saved as "" rather than NULL when empty), isActive and remarks. | `UpdateCustomerUser.aspx.cs:62-95` | customerUsers |
| MD-195 | Delete customer user removes **only the `customerUsers` row**. The AspNetUser (and its Client role) remains, so the credentials still authenticate (see MD-224). | `CustomerUsers.aspx.cs:69-80`, `BE_CustomerUser_Delete` | customerUsers |
| MD-196 | Reset password (admin): new password + confirm, same regexes as MD-190. Implemented as `RemovePassword(userSecId)` + `AddPassword(userSecId, new)`. | `CustomerUser/ResetPassword.aspx.cs:30-37` | AspNetUsers |
| MD-197 | Customer-user list filters: text (matches customer name or full name, **not username**), customer, status. Columns: full name, customer, username. Rows without a matching AspNetUser are hidden (inner join). | `CustomerUsers.aspx.cs:96-98`, `BE_CustomerUser_Search` | — |
| MD-198 | A client user's visible deals are those of their customer (`BE_CustomerUser_SelectbyUserId` → `BE_Deal_SelectByCustomerId`). Admins see all deals. | `DataService.cs BinddealbyCustomers` | — |

### 2.16 Employee (الموظفين) — internal logins

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-200 | AddEmployee required fields: <br>- username, `^[a-zA-Z0-9_-]{3,15}$`; if it exists the page shows "اسم المستخدم موجود بالفعل برجاء اختيار اسم آخر" <br>- password (rules as MD-190) and confirm <br>- name <br>Optional: address, mobile 1, mobile 2 (MaxLength 11; format regex commented out, **not validated**), job title, hire date (calendar), roles, remarks. | `Employee/AddEmployee.aspx(.cs):36-75` | — |
| MD-201 | The role checklist shows **all roles except Id "4"**. Zero roles is allowed. | `AddEmployee.aspx.cs:29-33` | AspNetRoles |
| MD-202 | Hire date: empty → **today (`DateTime.Now`)** on Add. Parsed with culture-dependent `Convert.ToDateTime` (Update uses `ParseExact dd/MM/yyyy`; empty → NULL). | `AddEmployee.aspx.cs:41-45`; `UpdateEmployee.aspx.cs:106-112` | hiringDate |
| MD-203 | On save: (1) create the Identity user, (2) add each checked role by Name, (3) insert the employee with `supervisorId = NULL`, company = NULL, qualification = NULL and isActive = true. If Identity fails, its first error message is shown. Not transactional. | `AddEmployee.aspx.cs:57-76` | AspNetUsers, AspNetUserRoles, employees |
| MD-204 | Supervisor, national ID, company and qualification fields are commented out. **Update always writes supervisorId = NULL and idNo = NULL.** | `UpdateEmployee.aspx.cs:107,112` | employees |
| MD-205 | UpdateEmployee roles: remove **all** current roles, then add the checked ones (full replace). | `UpdateEmployee.aspx.cs:91-100` | AspNetUserRoles |
| MD-206 | Delete employee: (1) try `DELETE employees` (on failure show showErrorMessage), then (2) **always** attempt `UserManager.Delete(AspNetUser)`, swallowing errors. Because of FK employees.userSecId → AspNetUsers (no cascade), step 2 fails if step 1 failed (e.g. the employee has visits). In practice, a deletable employee also loses their login. | `Employees.aspx.cs:104-128` | employees, AspNetUsers |
| MD-207 | **Activate/Deactivate employee is wired to the wrong SP**: TableAdapter method `BE_Employee_ActivateDeactivate` maps to `dbo.BE_Industry_ActivateDeactivate`. Clicking the employee toggle flips `industries.isActive` for the industry whose id equals the employeeId, and leaves the employee unchanged. The intended rule (SP `BE_Employee_ActivateDeactivate` exists): toggle `employees.isActive`. | `RetailDataSet.xsd` (Employee adapter); `Employees.aspx.cs:137,146` | industries (bug) / employees (intent) |
| MD-208 | Employee list: on first load there is no role filter (`SearchAllNoRoles`, or `SearchNoRoles` by status). The Search button uses `BE_Employee_Search(name, roleId, isActive)` when a role is chosen, else `SearchNoRoles(name, isActive)`. **In the Search path, status "All" (−1) is treated as Inactive.** | `Employees.aspx.cs:49-68,78-100` | — |
| MD-209 | Employee search with a role inner-joins roles: employees with no role are excluded, and an employee with several roles appears once per role. Search matches the employee name only (not the username). Columns: name, username. | `BE_Employee_Search` | — |
| MD-210 | Reset employee password works as MD-196. | `Employee/ResetPassword.aspx.cs` | AspNetUsers |
| MD-211 | Supervisors are employees with `supervisorId = -1` (`BE_Employee_SelectAllSupervisors`). The admin UI cannot set it (used by other areas). | SP | — |

### 2.17 Identity, login and authorization

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-220 | Authentication is OWIN cookie auth (ASP.NET Identity 2.1). Login path `/Account/Login`; root `<authentication mode="None">`. | `App_Start/Startup.Auth.cs`, `Web.config` | — |
| MD-221 | Login: `UserManager.Find(username.Trim(), password)`. Invalid → "Invalid username or password". | `Account/Login.aspx.cs:31,85` | — |
| MD-222 | If an **employee** row exists for the user and it is inactive → "Inactive user", no sign-in. If active → sign in with a **persistent cookie** (RememberMe forced true) and redirect to ReturnUrl or `~/`. | `Login.aspx.cs:38-53` | — |
| MD-223 | Otherwise the user is treated as a **customer user**: if inactive → "User is Inactive". Else sign in (persistent) and redirect to ReturnUrl or `~/ClientSite/dashboard.aspx`. | `Login.aspx.cs:56-74` | — |
| MD-224 | A valid Identity user with neither an employee nor a customerUsers row (e.g. after MD-195 or MD-226) causes an unhandled `IndexOutOfRange` crash on login (`Rows[0]`). | `Login.aspx.cs:60` | — |
| MD-225 | Deactivating an employee/customer user blocks **new** logins only. Existing persistent cookies stay valid (no security-stamp check). | Login + Startup | — |
| MD-226 | `Account/Register.aspx` is reachable anonymously. It creates an Identity user (no role, no profile) and signs it in (self-registration). The Register link is hidden in the UI only. | `Account/Register.aspx.cs` | AspNetUsers |
| MD-227 | `Account/Manage.aspx` (change/set own password) requires authentication (`deny users="?"`). | `Account/Web.config` | AspNetUsers |
| MD-228 | `/ClientSite/*` allows roles **Admins** and **Client**. Client.master shows the customer name for clients. | `ClientSite/Web.config:7-8`, `Client.master` | — |
| MD-229 | The Web API `/api/Product/*` (ProductController) and `WebService.asmx`/`DataService` live **outside `/Admin`**, and have no `[Authorize]` attribute, so they are callable anonymously. This includes insert/update/delete/activate of products. | `App_Code/ProductController.cs` | products |
| MD-230 | Role names used for authorization: "Admins" (back office) and "Client" (client portal). Other roles (e.g. auditors/supervisors) exist in `AspNetRoles` (with `displayName`, `isActive`) but are only meaningful in other areas (mobile/visits). | `Site.master`, `Web.config` | AspNetRoles |

### 2.18 Choice lists (قوائم الاختيارات) and choices

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-240 | AddChoiceList: Ar/En use Standard validation. Choices are added in-page: each needs an Ar text and an En text (Standard Ar/En validation per choice). **At least 2 choices** are required (client check "يجب اضافة خيارين علي الاقل"). | `ChoiceList/AddChoiceList.aspx:18-92` | — |
| MD-241 | On save: insert the list (`isAppRecord = 0`, `isActive = 1`), then insert each choice with `choiceOrder` = its 1-based position and `choiceValue = NULL`. There are no name uniqueness checks. Not transactional. | `AddChoiceList.aspx.cs:24-37`, `BE_ChoiceList_Insert`, `BE_Choices_Insert` | choiceLists, choices |
| MD-242 | Choice lists with `isAppRecord = 1` (system lists) are shown with CSS `AppRecordblue`. Their toggle, edit and delete buttons are **disabled** in the list. | `ChoiceLists.aspx:78-89`, `.cs:44-56` | — |
| MD-243 | UpdateChoiceList: if isAppRecord, the name/remarks/isActive/add-choice controls are disabled. Otherwise it saves Ar.Trim, En.Trim, isActive and remarks.Trim. The "Remove" link in its choices grid does nothing. | `UpdateChoiceList.aspx.cs:29-50,65-76` | choiceLists |
| MD-244 | Adding a choice from UpdateChoiceList/UpdateChoices appends it with `order = current count + 1`. `choiceValue` = the En text parsed as an integer if numeric, else NULL. The client En validation requires a leading Latin letter, so numeric values are only reachable by bypassing JS. | `UpdateChoiceList.aspx.cs:78-92`, `UpdateChoices.aspx.cs:111-126` | choices |
| MD-245 | UpdateChoices: edit a choice's Ar/En text (order kept; choiceValue recomputed as in MD-244), delete a choice (FK errors → showErrorMessage), and move up/down. Move swaps **by assigning `order−1`/`order+1` from the displayed order**. With gaps after deletes this can create duplicate orders. Choices display ordered by `choiceOrder`. | `UpdateChoices.aspx.cs:27-155` | choices |
| MD-246 | UpdateChoices does **not** check isAppRecord, so system choice lists' choices can be edited, reordered and deleted through it. | `UpdateChoices.aspx.cs` | choices |
| MD-247 | Choice list search: text on Ar/En + status, ordered by id desc. The **paging handler is empty, so paging does not work**. | `ChoiceLists.aspx.cs:44-47,89-103` | — |
| MD-248 | Choice list delete: blocked if any question uses it (FK, no cascade). It cascades its choices. | FKs | — |

### 2.19 Questions (الأسئلة) and survey assignment

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-250 | AddQuestion required fields: question type, answer format, Ar text (Standard Ar), **Ar short name** (Standard Ar; column max 50), En text (Standard En), and at least one "related to" survey checkbox (client + server validator). Optional: dependent question (any question, incl. inactive), remarks. | `Questions/AddQuestion.aspx:26-110`, `.cs:143-150` | — |
| MD-251 | Question type 1 (multiple choice) requires a choice list. Type 2 forces choice list = 1 and answer format = 1, both disabled (likely the system Yes/No list). Any other type disables and clears the choice list. | `AddQuestion.aspx.cs:176-198`, `.aspx:91-96` | questions |
| MD-252 | "Related to" checkboxes are bound to `BE_Survey_SelectAll` (all surveys except 2). The code assumes item[0] = survey 1 (Manufacturer), item[1] = survey 3 (Brand), item[2] = survey 4 (Product) by **index**. | `AddQuestion.aspx.cs:67-82,116-124` | — |
| MD-253 | The "cooler question?" checkbox is enabled only when exactly the Manufacturer survey is selected. Otherwise it is unchecked and disabled. | `AddQuestion.aspx.cs:127-139` | — |
| MD-254 | On save: <br>1. Insert the question (`isVisitLog = 0`, `isAppRecord = 0`, `isActive = 1`, texts trimmed). <br>2. Insert a **default report**: `reports(name = Ar text, nameEn = En text, reportTypeId = questionTypeId, isAppRecord = 0, isDefault = 1, isActive = 1, remarks)`. <br>3. Link them with `reportsQuestions(order 0, isRequired 1)`. <br>4. For each selected survey insert `surveysQuestions(surveyId, questionId, order 0, isCooler)` and `surveysReports(surveyId, reportId, isCooler)`. isCooler is only set for survey 1. <br>Not transactional. | `AddQuestion.aspx.cs:24-85` | questions, reports, reportsQuestions, surveysQuestions, surveysReports |
| MD-255 | A new question is **not** pushed to existing manufacturers/brands/products. Those links are created only for objects created later (MD-092/102/124), or by an admin through the Brand/Manufacturer/Product question pages (MD-262+). | SPs | — |
| MD-256 | UpdateQuestion: **question type cannot be changed** (dropdown disabled). Surveys already linked are shown checked and **disabled** (they cannot be unlinked). New surveys can be added: the inserts are wrapped in try/catch so duplicates are ignored. If linked to survey 1 as a cooler question, cooler and surveys are locked. | `UpdateQuestion.aspx.cs:17-28,52-127,256-290` | surveysQuestions, surveysReports |
| MD-257 | UpdateQuestion saves texts (trimmed), dependent question, choice list, answer format, isActive and remarks. It **always writes isVisitLog = 0 and isAppRecord = 0**, so editing a system (app-record) question turns it into a normal, deletable question. | `UpdateQuestion.aspx.cs:45-50`, `BE_Questions_Update` | questions |
| MD-258 | UpdateQuestion requires a default report to exist (`BE_Reports_SelectDefaultbyQuestion(...).Rows[0]`), otherwise the page crashes. | `UpdateQuestion.aspx.cs:257` | — |
| MD-259 | Question list: text (matches Ar, En **or short text**), question type (empty = all), status. Ordered by id desc. Columns: text, short text, type. The toggle is allowed even for app records. **Delete is hidden for app-record questions**. | `Questions.aspx:86-106`, `.cs:96-112` | — |
| MD-260 | Delete question asks confirm "…حذف هذا السؤال و التقارير المرتبطة به؟". It runs `BE_Questions_Delete`, which **cascades** to reportsQuestions, surveysQuestions and brand/manufacturer/product question links, plus anything cascading from them (campaign question rows). It is blocked by FK from questions.dependQuestionId and survey answers. Then it runs `BE_Questions_DeleteReport`. | `Questions.aspx.cs:23-38` | many |
| MD-261 | `BE_Questions_DeleteReport` runs after the cascade, so its first statement finds nothing. Its second statement **deletes every report in the system that has no reportsQuestions row**, not just this question's report. | `BE_Questions_DeleteReport` | reports (global) |
| MD-262 | ManufacturerQuestions page (not linked in the menu; menu item commented out): lists **active** manufacturers. Selecting one opens a popup with two grids. <br>- Grid 1: survey-1 non-cooler questions. <br>- Grid 2: cooler questions (`isCoolerQuestion = true`, includes survey 2). <br>Each question is checked if the manufacturer has an **active** link. Save upserts every row (`BE_ManufacturerQuestions_Update`: update isActive or insert). | `ManufacturerQuestions.aspx.cs:23-132` | manufacturersQuestions |
| MD-263 | BrandQuestions page (unlinked): lists **active** brands filtered by manufacturer + text. The industry/segment dropdowns are shown but ignored. The popup lists survey 3 questions **plus all survey 2 (cooler) questions**, because `BE_SurveyQuestions_Search` always ORs surveyId = 2. Save upserts `brandsQuestions` (`UpdateBrandQuestions`). | `BrandQuestions.aspx.cs:33-100`, SP | brandsQuestions |
| MD-264 | ProductsQuestions page (unlinked): lists active products (with active packs) filtered by industry, segment, category, manufacturer, brand and text. The popup lists survey 4 (+ survey 2) questions. Save upserts `productsQuestions`. | `ProductsQuestions.aspx.cs:22-113` | productsQuestions |
| MD-265 | `Questions_old.aspx` is unreferenced, so it is out of scope. | grep | — |

### 2.20 Lookups / cascades shared by admin pages

| ID | Rule | Legacy source | Data |
|---|---|---|---|
| MD-270 | `BindIndusrty`: all industries (incl. inactive). `BindManufacturer`: all manufacturers. `BindCity`: all cities. | `WebService.cs` | — |
| MD-271 | `BindSegment(industry)`: active segments. `BindRegion(city)`: active regions. `BindDistrict(region)`: active districts. `BindBrand(manufacturer)`: active brands (any segment). `BindClassification(segment)`: active classifications. | `WebService.cs` | — |
| MD-272 | `BindCategory`/`BindSubCategories(segment)`: categories of the segment **regardless of status**. `BindCategoryByClassification`: categories of a classification. | `WebService.cs` | — |
| MD-273 | `BindUse`: all pack uses. `BindType(use)`: types having an active pack with that use; it stores the use in `Session["packUse"]`. `BindUnit(type)`: units having an active pack with that type and the session use. `BindSize(unit)`: sizes of active packs (value = packSize). | `WebService.cs` | session |
| MD-274 | Report selector user controls (`ManufacturerController*.ascx`, `BrandController*.ascx`, `ProductControlelr*.ascx`, used by ClientSite reports) list the manufacturers/brands/products **assigned to the selected campaign** for surveys 1/3/4 and return a comma-separated id list. They belong to the reporting area. | root `*.ascx.cs` | — |
| MD-275 | `ProductController.aspx` and `Controller.aspx` (Admin) are unlinked prototypes (city/region/district checkbox trees kept in ViewState, no persistence). `ProductsMain.aspx` is an unlinked iframe host for Brands/Manufacturers. None carry business logic to migrate. | `Admin/*.aspx.cs` | — |

---

## 3. Screen inventory

| Page | Purpose | Fields | Actions | SPs called |
|---|---|---|---|---|
| City/Cities | City list | text, status | add, edit, toggle, delete, reset | BE_City_SearchAll/Search, _ActivateDeactivate, _Delete |
| City/AddCity, UpdateCity | Create/edit city | Ar, En, (isActive) | save, cancel | BE_City_Insert / _SelectByID, _Update |
| Region/Regions | Region list | city, text, status | add/edit/toggle/delete | BE_City_SelectAll, BE_Region_SearchAll/Search, _ActivateDeactivate, _Delete |
| Region/AddRegion, UpdateRegion | Create/edit region | city, Ar, En, (isActive) | save | BE_City_SelectAll, BE_Region_Insert/_SelectByID/_Update |
| District/Districts | District list | city→region, text, status | add/edit/toggle/delete | BE_District_SearchAll/Search, _ActivateDeactivate, _Delete; WS BindCity/BindRegion |
| District/AddDistrict, UpdateDistrict | Create/edit district | city→region, Ar, En, remarks, (isActive) | save | BE_District_Insert/_SelectByID/_Update, BE_Region_SelectByID |
| Industry/Industries, Add/UpdateIndustry | Industry CRUD | Ar, En, remarks, (isActive) | standard | BE_Industry_* |
| Segment/Segments, Add/UpdateSegment | Segment CRUD | industry, Ar, En, storedInCoolers (ignored), remarks, (isActive) | standard | BE_Industry_SelectAll, BE_Segment_* |
| Classification/classifications, Add/UpdateClassification | Classification CRUD | industry→segment, Ar, En, remarks, (isActive) | standard | BE_Classifications_*, WS BindSegment |
| ChildCatgeory/ChildCategories, Add/UpdateChildCategory | Category CRUD | industry→segment→classification, Ar, En, short name, remarks, (isActive) | standard | BE_Category_*, WS BindClassification |
| Manufacturer/Manufacturers, Add/UpdateManufacturer | Manufacturer CRUD | Ar, En, logo path (ignored), provide-coolers (hidden), remarks, (isActive) | standard | BE_Manufacturer_* |
| Brand/Brands | Brand list | manufacturer, industry→segment, text, status | add/edit/toggle/delete | BE_Manufacturer_SelectAll, BE_Brand_SearchAll/Search/_ActivateDeactivate/_Delete |
| Brand/AddBrand | Brand + initial products | Ar, En, manufacturer, industry→segment, remarks; grid: category, use→type→unit→size | add grid row, remove grid row, save | BE_Brand_Insert, BE_Pack_Search, BE_Product_Insert; WS cascades |
| Brand/updateBrand | Brand edit + product management | Ar, En, manufacturer, industry→segment, isActive, remarks; Angular product grid | save brand; add/edit/activate/deactivate/delete product | BE_Brand_SelectByID/_Update, BE_Product_SearchByBrandID; API: BE_Product_API_Insert/_Update/_ActivateDeactivate/_Delete, BE_Pack_Search, BE_PackType_Search, BE_PackSizeUnit_Search, BE_Category_SearchBySegment |
| Product/Products, AddProduct, UpdateProduct | Orphaned legacy product pages (non-functional) | — | — | BE_Product_Insert, BE_Pack_Insert, BE_PackSegment_Insert, BE_Product_SearchPacks |
| Pack/Packs, Add/UpdatePack | Pack CRUD | size, unit, use, type, remarks, (isActive) | standard | BE_PackSizeUnit_Select, BE_PackUse_Select, BE_PackType_SelectAll, BE_PackSizeUnit_SelectByID, BE_Pack_* |
| PackType/PackType, Add/UpdatePackType | Pack type CRUD | Ar, En, remarks, (isActive) | standard (no status filter) | BE_PackType_* |
| PackUnit/PackUnit, Add/UpdatePackUnit | Pack unit CRUD (add/update broken) | name, unit value, (isActive) | standard | BE_PackSizeUnit_* |
| Chain/Chains, Add/UpdateChain | Chain CRUD | Ar, En, remarks, (isActive) | standard | BE_Chain_* |
| Outlet/Outlets | Outlet list | date from/to, type, chain, city→region→district, text, status | add/edit/toggle/delete | BE_OutletType_SelectAll, BE_Chain_SelectAll, BE_Outlet_SearchAll/Search/_ActivateDeactivate/_Delete |
| Outlet/AddOutlet | Create outlet | type, chain, Ar, En, address, city→region→district, tel, fax, contact (name/tel/email), X, Y, grade (hidden), image, remarks; outlet-type segment grid | save; add/remove type-segment | BE_Outlet_Insert, BE_OutletSegment_Insert, BE_OutletTypeSegments_Search, BE_OutletTypeSegment_Insert/_Delete |
| Outlet/UpdateOutlet | Edit outlet | same + image path text, isActive (ignored) | save | BE_Outlet_SelectByID, BE_Outlet_Update |
| Excel/outletimport | Bulk outlet import | Excel file | upload, download issues | RPT_Chains_GetByChainName, RPT_OutletTypes_GetByTypeName, RPT_Districts_GetByDistrictName, RPT_Outlets_Check_ByOutletNameDistrictId, RPT_Outlet_Insert_Batch |
| OutletMain, ProductsMain | Iframe tab hosts (unlinked) | — | tabs | — |
| Customer/Customers, Add/UpdateCustomer | Customer CRUD | Ar, En, address, phone, email, fax, contact name/phone/email, remarks, (isActive ignored) | standard | BE_Customer_* |
| CustomerUser/CustomerUsers | Client user list | text, customer, status | add/edit/toggle/delete/reset password | BE_Customer_SelectAll, BE_CustomerUser_SearchAll/Search/_ActivateDeactivate/_Delete |
| CustomerUser/AddCustomerUser, UpdateCustomerUser | Client user create/edit | customer, username, password+confirm (add), full name, mobile1/2, email, job, isActive (update), remarks | save | Identity Create/AddToRole/FindByName; BE_CustomerUser_Insert/_SelectbyId/_Update |
| CustomerUser/ResetPassword, Employee/ResetPassword | Admin password reset | new password + confirm | save | Identity RemovePassword/AddPassword; BE_Employee_SelectByID / BE_CustomerUser_SelectbyId |
| Employee/Employees | Employee list | text, role, status | add/edit/toggle (broken)/delete/reset password | BE_UserRole_SelectAll, BE_Employee_Search/SearchNoRoles/SearchAllNoRoles, BE_Industry_ActivateDeactivate (bug), BE_Employee_Delete |
| Employee/AddEmployee, UpdateEmployee | Employee create/edit | username, password (add), name, address, mobile1/2, job, hire date, roles, remarks, (isActive) | save | Identity Create/AddToRole/RemoveFromRoles/GetRoles; BE_Employee_Insert/_SelectByID/_Update, BE_UserRole_SelectAll/_SelectByID/_SelectByUserID |
| ChoiceList/ChoiceLists | Choice list list | text, status | add/edit/toggle/delete (disabled for app records) | BE_ChoiceList_SearchAll/Search/_ActivateDeactivate/_Delete |
| ChoiceList/AddChoiceList | Create list with choices | Ar, En, remarks; choice Ar/En | add choice, remove choice, save | BE_ChoiceList_Insert, BE_Choices_Insert |
| ChoiceList/UpdateChoiceList | Edit list header, append choices | Ar, En, remarks, isActive; choice Ar/En | save, add choice, go to edit choices | BE_ChoiceList_SelectbyId/_Update, BE_Choices_SelectbyChoiceListId/_Insert |
| ChoiceList/UpdateChoices | Edit/reorder/delete choices | choice Ar/En | edit, move up/down, delete, add | BE_Choices_Update/_ReOrder/_Delete/_Insert/_SelectbyChoiceListId |
| Questions/Questions | Question list | text, type, status | add/edit/toggle/delete | BE_QuestionType_SelectAll, BE_Questions_SearchAll/Search/_ActivateDeactivate/_Delete/_DeleteReport |
| Questions/AddQuestion | Create question | Ar, En, short, dependent question, type, choice list, answer format, related surveys, cooler flag, remarks | save | BE_QuestionType_SelectAll, BE_QuestionAnswerFormats_SelectAll, BE_Survey_SelectAll, BE_Questions_SelectAll, BE_ChoiceList_SelectAll, BE_Questions_Insert, BE_Reports_Insert, BE_ReportsQuestion_Insert, BE_SurveyQuestions_Insert, BE_SurveyReports_Insert |
| Questions/UpdateQuestion | Edit question | as Add + isActive (type locked) | save | BE_Questions_SelectByID/_Update, BE_Reports_SelectDefaultbyQuestion, BE_SurveyQuestions_SelectByQuestion/_Insert, BE_SurveyReports_Insert |
| Questions/ManufacturerQuestions, BrandQuestions, ProductsQuestions | Per-object question enablement (unlinked) | filters; popup checklist | select, save | BE_SurveyQuestions_Search, BE_ManufacturerQuestions_SelectByManufacturerID/_Update, SelectQuestionsByBrandID/UpdateBrandQuestions, BE_ProductQuestion_SelectByProductID/_Update, BE_Manufacturer_Search, BE_Brand_Search, BE_Product_Search |
| Account/Login | Sign in | username, password | login | Identity Find/SignIn; BE_Employee_SelectByUserId, BE_CustomerUser_SelectbyUserId |
| Account/Register | Self-registration (hidden link, open) | username, password | register | Identity Create/SignIn |
| Account/Manage | Change own password | old/new | change/set | Identity ChangePassword/AddPassword |

---

## 4. Stored procedures used (actual behaviour)

**Geography**
- `BE_City_Insert/Update`, `BE_Region_Insert/Update`, `BE_District_Insert/Update`: dup-check Ar (50000) then En (60000), globally. Then INSERT/UPDATE and return the row. Update excludes self.
- `BE_City/Region/District_Search`: optional parent id (−1 = all) + LIKE on Ar/En + `isActive = @isActive`. `_SearchAll` is the same without the status filter. District search joins region/city names.
- `BE_*_ActivateDeactivate` (all entities): `UPDATE … SET isActive=@isActive WHERE id=@id`. `BE_*_Delete`: plain DELETE.
- `BE_Region_SelectByCityID`, `BE_District_SelectByRegionID`/`SelectByID` (adds cityId): simple selects, used by cascades and prototypes.

**Taxonomy**
- `BE_Industry_Insert`: dup-check. Insert without isActive (default 1). `BE_Industry_Update`: dup-check, sets isActive.
- `BE_Segment_Insert/Update`: dup-check. They persist `storedInCoolers` as passed. `BE_Segment_Search(industry, name, storedInCoolers, isActive)`.
- `BE_Classifications_Insert/Update`: dup-check. They store parent/isParent as passed (NULL). `_SearchBySegment`: active only.
- `BE_Category_Insert`: dup-check. Inserts classificationId, names, short name and remarks (ignores segment/parent). `BE_Category_Update`: dup-check, update, then **EXEC BE_Product_UpdateNames**. `BE_Category_SearchBySegment`: no status filter.

**Manufacturer / brand / product**
- `BE_Manufacturer_Insert`: dup-check. Insert, then a cursor attaches all survey-1 questions (and intends survey-2 if provideCoolers). The whole body is in TRY/CATCH with an empty CATCH.
- `BE_Manufacturer_Update`: dup-check, update incl. logo/provideCoolers.
- `BE_Brand_Insert`: dup-check. Insert, then attach all survey-3 questions. The output id is re-selected by name+manufacturer+active.
- `BE_Brand_Update`: dup-check, update, then **EXEC BE_Product_UpdateNames**.
- `BE_Product_Insert` / `BE_Product_API_Insert`: no dup check (the UNIQUE triple enforces it). productNameEN is computed from brand/category/pack/unit-letters/type EN. Then attach all survey-4 questions. API_Insert returns `ProductId`.
- `BE_Product_Update`: rejects a duplicate Ar productName (50000), recomputes productNameEN, updates.
- `BE_Product_UpdateNames`: rewrites productName, productNameEN and productAlias for **all** products (format in MD-112). The usage map lists it as UNUSED, but it is called from 5 SPs.
- `BE_Product_Search`: joins the full taxonomy + pack + manufacturer. Filters industry/segment/category/brand/manufacturer/text/status and **packs.isActive = 1**.
- `BE_Product_SearchByBrandID`: precedence bug (MD-128).
- `BE_Product_ActivateDeactivate` / `_Delete`: simple.

**Packs**
- `BE_Pack_Insert`: TRY insert → output new id; CATCH → −1 (any error).
- `BE_Pack_Update`: update + **EXEC BE_Product_UpdateNames**.
- `BE_Pack_Search(size bigint, use, unit, type, isActive)`: −1 wildcards, ordered by unit, type.
- `BE_PackType_Insert/Update`: dup-check. Update also runs UpdateNames. `BE_PackType_SelectByID`: **active only**. `BE_PackType_Search(use)`: distinct types having active packs with that use.
- `BE_PackSizeUnit_Insert/Update`: dup-check. Update runs UpdateNames. `BE_PackSizeUnit_Search(type,use)`: units having active packs.
- `BE_PackSegment_Insert`: TRY insert → −1; CATCH → existing segmentId (only used by orphan pages).

**Chains / outlets**
- `BE_Chain_Insert/Update`: dup-check. `BE_Chain_Search(All)`: excludes chainId −1. `BE_Chains_GetById`: adds virtual −88/−77 rows.
- `BE_Outlet_Insert`: dup-check of Ar then En **within the district**. Insert; output id. `BE_Outlet_Update`: same check excluding self; updates all columns incl. creatorUserId.
- `BE_Outlet_Search(All)`: joins geography/type/chain (LEFT). Filters type/chain(NULL = all)/city/region/district/text/status and a creation-date range (date part, open-ended bounds).
- `BE_OutletTypeSegment_Insert`: TRY insert → −1; CATCH → existing outletTypeId. `_Delete`: delete the link. `BE_OutletTypeSegments_Search(type)`: segments + industry names.
- `BE_OutletSegment_Insert`: TRY insert → −1; CATCH → existing outletId.
- `RPT_Outlet_Insert_Batch`: plain insert incl. creationDate. `RPT_Outlets_Check_ByOutletNameDistrictId`: count by Ar name + district. `RPT_*_GetBy*Name`: exact-name lookups.

**Customers / users**
- `BE_Customer_Insert/Update`: plain insert/update, no checks. `BE_Customer_Search(All)`: LIKE on Ar/En/contactPerson (Search also by status).
- `BE_CustomerUser_Insert/Update`: plain. (Insert's trailing SELECT filters on `customerId = SCOPE_IDENTITY()`, which is harmless but wrong.) `_Search(All)`: inner joins customers and AspNetUsers; LIKE on customer name/full name; optional customer; status. `_SelectbyUserId`: returns customerNameEN as customerName.
- `BE_Employee_Insert/Update`: plain (Update includes idNo, supervisorId). `BE_Employee_Search(name, roleId, isActive)`: joins roles (one row per role). `_SearchNoRoles`/`_SearchAllNoRoles`: no role join. `_SelectAllSupervisors`: supervisorId = −1. `BE_Employee_ActivateDeactivate`: exists but is **not called** (the adapter maps to the Industry SP).
- `BE_UserRole_SelectAll/SelectByID/SelectByUserID`: AspNetRoles reads. Insert/Update/Delete exist with no UI.

**Choice lists / questions**
- `BE_ChoiceList_Insert`: inserts isAppRecord = 0, isActive = 1. `_Update`: names/isActive/remarks. `_Search(All)`: LIKE Ar/En (+ status), id desc.
- `BE_Choices_Insert/Update/ReOrder/Delete`: plain row operations. `_SelectbyChoiceListId`: ordered by choiceOrder.
- `BE_Questions_Insert/Update`: plain. `_Search(All)`: LIKE on text/En/short + optional type (+ status), id desc. `_Delete`: delete (FK cascades). `_DeleteReport`: deletes reports linked to the question, then **all reports without questions**. `_SelectByID`: ISNULL dependent/choiceList to ''.
- `BE_Reports_Insert`, `BE_ReportsQuestion_Insert` (isRequired = 1), `BE_SurveyQuestions_Insert`, `BE_SurveyReports_Insert`: plain inserts. `BE_Reports_SelectDefaultbyQuestion`: the isDefault report of the question.
- `BE_SurveyQuestions_Search(survey)`: questions of the survey **OR survey 2**. `BE_Survey_SelectAll`: excludes survey 2.
- `BE_ManufacturerQuestions_Update`, `UpdateBrandQuestions`, `BE_ProductQuestion_Update`: upsert isActive per (object, question). `…SelectBy…ID`: rows of the object.

---

## 5. Defects and security issues — do NOT carry over (keep the intent)

| # | Defect (legacy behaviour) | Intended behaviour for the rewrite |
|---|---|---|
| D-01 | **Employee activate/deactivate flips `industries.isActive`** (wrong SP mapping) (MD-207). | Toggle `employees.isActive`. Data repair: audit industries toggled by mistake. |
| D-02 | UpdateCustomer reads the wrong ViewState key, so the update is a no-op. It also forces isActive = true and logo = NULL (MD-183/184). | Update the customer by id. Honour isActive. Preserve the logo unless changed. |
| D-03 | Segment `storedInCoolers` is always true (Add passes true in the wrong slot; Update hard-codes true) (MD-060/061). | Expose and persist the checkbox. Decide the default (DB default is 0). |
| D-04 | Pack units cannot be added/updated (NULL into NOT NULL EN name/letters; silent failure) (MD-150). | Capture Ar/En name and Ar/En letters (required, max 5). Show errors. |
| D-05 | Product name formats diverge between creation (MD-106) and the global regeneration (MD-112). Regeneration rewrites **all** products on any brand/category/pack/type/unit edit. | Define one canonical name formula. Recompute only affected products (or compute on read). |
| D-06 | Editing a product re-activates it and wipes its remarks (MD-125). | Preserve isActive/remarks unless edited. |
| D-07 | Fractional pack sizes break product creation and pack search (`Int32.Parse`, `bigint` param) (MD-127). | Use decimal pack sizes end-to-end. |
| D-08 | Outlet coordinates are integer-only. −1 is used as an "empty" sentinel (MD-162). | Nullable decimal lat/long with range validation. |
| D-09 | Outlet `creatorUserId` is a hard-coded GUID on add and is overwritten on update (MD-165). | Creator = current user at creation; never overwritten. Add modifiedBy if needed. |
| D-10 | Outlet update forces isActive = true (MD-169). Customer update does the same (D-02). | Honour the checkbox. |
| D-11 | Outlet image saved with the client filename into a web folder; the absolute server path is stored; no type/size validation (MD-164). Excel import also saves with the client filename. | Store blobs with generated names, validate content type/size, store a relative key. |
| D-12 | Editing an outlet type's segments from the Add Outlet page silently changes configuration for all future outlets (MD-168). | Separate the Outlet-Type ↔ Segment admin screen. Let the outlet form choose its own segments, defaulting from the type. |
| D-13 | Employee delete then deletes the login regardless (errors swallowed) (MD-206). Customer-user delete leaves an orphan login that crashes the login page (MD-195/224). | Delete/deactivate the profile and identity together in one transaction. Prefer deactivation. Handle the "no profile" case at login with a proper message. |
| D-14 | Deactivation does not revoke existing persistent cookies (MD-225). | Validate the security stamp / active flag on each request (or short-lived tokens). |
| D-15 | **Open self-registration** at `Account/Register.aspx` (MD-226). | Remove. Users are created only by admins. |
| D-16 | **Unauthenticated Web API and web services** (`/api/Product/*` mutating endpoints, `WebService.asmx`, `DataService`) (MD-229). | Require auth: role Admins for master-data mutation, scoped access for lookups. |
| D-17 | **Plaintext report-server credentials in `Web.config` appSettings** (values intentionally not reproduced here). | Move to a secret store; rotate the exposed credentials. |
| D-18 | Validation is client-side only (Ar/En rules, required fields, regexes). | Enforce all rules server-side (DTO validation) as well as client-side. |
| D-19 | Multi-step saves are not transactional: brand + products; manufacturer + question links (with swallowed errors); question + report + survey links; identity user + profile + roles; outlet + segments; choice list + choices. | Wrap each in one transaction. |
| D-20 | Silent failures: AddBrand product insert errors, AddCustomerUser identity errors, pack-unit errors, manufacturer insert CATCH. | Surface every validation/DB error to the user. |
| D-21 | `BE_Questions_DeleteReport` deletes **every** report without questions system-wide (MD-261). | Delete only the question's own default report (or rely on cascade). |
| D-22 | UpdateQuestion resets `isAppRecord` and `isVisitLog` to 0 (MD-257). | Preserve system flags. App-record questions must stay non-deletable. |
| D-23 | UpdateChoices ignores `isAppRecord` (MD-246). Reorder can create duplicate orders (MD-245). The choice-list paging handler is empty (MD-247). | Protect system lists. Reorder by swapping actual order values / renumbering. Implement paging. |
| D-24 | Survey-index assumptions (checkbox index → survey 1/3/4). Survey 2 questions leak into the brand/product popups (MD-252/263/264). | Bind by survey id. Show cooler questions only for manufacturers that provide coolers. |
| D-25 | `BE_Manufacturer_Insert` never attaches cooler (survey 2) questions because of the IF/cursor bug (MD-093). | If isProvideCoolers, attach survey-2 questions. |
| D-26 | Employee list "All" status is treated as Inactive in Search (MD-208). The district list ignores the city-only filter (MD-043). Brand-question page filters are ignored (MD-263). Segment/manufacturer list filters are ignored (MD-063/095). | Implement the filters as labelled. |
| D-27 | Inverted Activate/Deactivate command naming (MD-008). | Use a clear "Deactivate (freeze)" / "Activate" pair with confirmation for deactivation. |
| D-28 | UpdatePackType crashes for inactive types (MD-148). UpdateQuestion crashes without a default report (MD-258). Login crashes without a profile (MD-224). AddBrand crashes without a segment (MD-100). | Load by id regardless of status. Null-safe handling. Required-field validation. |
| D-29 | Category short name silently truncated to 30 (MD-082). Inconsistent trimming (MD-016). UpdateCity validation weaker than Add (MD-024). | Consistent max lengths (column 50), trimming and validation on add and update. |
| D-30 | Identity username rule conflicts with the page regex ("-" allowed by the page, rejected by Identity) (MD-193). Employee mobile numbers are not validated while customer-user mobiles are. | One username policy. Consistent phone validation. |
| D-31 | AddEmployee hire date parsed with a culture-dependent parser; Update uses dd/MM/yyyy (MD-202). Excel import timestamp uses a 12-hour clock without AM/PM (MD-175). | ISO dates/UTC timestamps. |
| D-32 | AddBrand grid temp keys are random 0–99 and can collide on delete. | Client-side list with stable keys. |
| D-33 | Orphan/prototype pages (Product/*, Controller.aspx, ProductController.aspx, OutletMain, ProductsMain, *_old) and the dead link to `ParentCategory/Categories.aspx`. | Do not port. |
| D-34 | Hard deletes with FK-error-as-UX (MD-010). Deleting a brand cascades to all its products and their question links (MD-114). Deleting a customer cascades to its users (MD-186). | Prefer soft delete/deactivate. Block deletes with explicit dependency messages. Never cascade-delete products silently. |

---

## 6. Open questions

1. **Product naming:** which format is canonical: the creation-time Ar format `brand category size unitName type` (MD-106), or the regenerated `brand - category sizeLetters type` (MD-112)? Do reports or the mobile app depend on `productAlias`?
2. **Segment storedInCoolers:** what is it used for downstream (mobile/campaign/cooler surveys)? Since every segment is currently `1`, what should the migrated value be?
3. **Survey IDs** (1 Manufacturer, 2 Cooler, 3 Brand, 4 Product), **question type IDs** (1 = multiple choice, 2 = forced choice list 1 / answer format 1, presumably Yes/No) and **role Id "4"** (hidden from the employee role list, presumably "Client"): confirm against production seed data.
4. Should new survey questions be auto-attached to **existing** manufacturers/brands/products (today only new objects get them)? Are the unlinked Manufacturer/Brand/Product question pages still used (by direct URL)?
5. **Name uniqueness scope:** should regions/districts/brands/categories be unique globally (legacy) or per parent? Should inactive rows count as duplicates? Should Customers, Choice lists and Questions gain uniqueness checks?
6. Outlet grade: is A–D grading required (the UI hides it; only the Excel import sets it)?
7. Is the `packsSegments` link (written only by orphan pages) still read anywhere (mobile/reports)? If not, drop it.
8. Outlet ↔ segment: should outlet segments be editable per outlet after creation (no UI today)?
9. Should deactivating a parent (city, segment, manufacturer, brand) cascade to children or block new usage only?
10. The UpdateCustomer ViewState key mismatch (MD-184): confirm whether customers were ever editable in production. If not, current customer data reflects creation-time values only.
11. Supervisors (`supervisorId = -1`) and employee `idNo`/company/qualification: required in the new system? The admin UI no longer sets them.
12. The hard-coded outlet creator GUID: which account is it, and should historical outlets be re-attributed?
13. Client users' access to deals is by customer (MD-198). Is per-user deal assignment (`dealsUsers`) also enforced in the client site (other area)?
