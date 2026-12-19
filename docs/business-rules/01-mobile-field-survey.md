# 01 – Mobile Field-Survey Flow (server + app): Business-Rules Catalogue

Scope: the legacy surveyor mobile flow (login → visit plan → start visit → manufacturer, cooler, brand and product survey → finish/submit → offline resend).

Source abbreviations used in the tables:

| Prefix | Path |
|---|---|
| `API/` | `Retail Audit/Retail Audit Code Backup/Retail Audit Code Backup/Mobile APIs/RetailAuditMobileServerV2/App_Code/` |
| `SRV/` | `.../Mobile APIs/RetailAuditMobileServerV2/` (Web.config, .ini, .asmx) |
| `APP/` | `Retail Audit/.../Mobile App/RetailAuditingCode R2 V9_2021/RetailAuditingCode/app/` |
| `TIAPP` | `.../RetailAuditingCode/tiapp.xml` |
| `SP:` | `Audit/database/legacy-schema/dbo/StoredProcedures/<name>.sql` |
| `TBL:` | `Audit/database/legacy-schema/dbo/Tables/<name>.sql` |

Line numbers are 1-based in the original file.

---

## 1. Overview of the flow

1. **Login** (`index`). The user enters a user name and password. The app POSTs `Login` with header `MOBILE_APP-VERSION`. The server checks the ASP.NET Identity credentials, checks that the user maps to an `employees` row (`userSecId`), and checks that the app version equals `Web.config` `MOBILE_APP-VERSION` (`"2.0"`). It returns an employee JSON. The app stores that JSON in `USER_IDENTITY/UserInfo.usr`, and later launches skip the login screen.
2. **Visit plan** (`mainview` → `Visits`). The app calls `GetVisitsListForSurveyor`. The server returns a City → Region → District → Outlet → Visit tree plus header counters. The tree contains only active, not-finished (`statusId<>3`) visits of the employee whose schedule is in the **current calendar month and year**. Cities are always shown. Regions expand on tap to show districts and outlet cards. Each outlet shows one visit card: its first visit that has no pending local result file.
3. **Start visit**. Tapping an outlet requires location services to be on. It captures GPS asynchronously, resets the in-memory survey buffers and opens the `questionaire` TabGroup, which has two tabs: "المنتجات" (Products) and "المصنعين" (Manufacturers). The Manufacturers tab opens first.
   * The Manufacturers tab calls `startVisitAndGetManufacturerSurveyStructure`. That call stamps `visitDetails.startTime` and the start GPS, and returns the manufacturer questions and cooler questions per manufacturer.
   * The Products tab calls `GetProductsSurveyStructure`, which returns Industry → Segment → Brand (+brand questions) → Product (+product questions).
4. **Survey**. Each manufacturer or brand is a collapsible header. Opening it renders the questions by `questionTypeId`. **حفظ** (Save) validates the answers and pushes them into in-memory arrays (`collectData` event), then marks the header blue and "answered". Coolers are a repeatable row: "+" adds cooler N+1. Each product row has an "available in outlet" switch.
5. **Finish** ("انهاء الزيارة"). Finishing is blocked until every manufacturer and every brand has been saved and a GPS fix succeeded. A confirmation screen follows. On "Yes" the app serialises the whole visit to the local file `VISITS_RESULTS/<visitId>.vst`, then POSTs `WriteVisitSurvey`. The server upserts every answer through `MOB_Finish_Write*Surveys`, then sets `visitDetails.statusId=3`, the end time and end GPS, and overwrites the outlet coordinates. On `"Success"` the app deletes the local file.
6. **Offline resend**. Whenever the device network changes to online, every remaining `.vst` file is resent through `WriteVisitSurvey`. Visits that have a pending `.vst` file are hidden from the plan.

---

## 2. Rules table

### 2.1 Configuration, transport and session

| ID | Rule (precise, testable) | Legacy source | Data touched |
|---|---|---|---|
| MOB-001 | All mobile calls are HTTP **POST**, `Content-Type: application/x-www-form-urlencoded`, to `{ServerURL}/{WebMethodName}` on an ASMX service. Parameters are sent as form fields. HttpGet is also enabled server-side. | APP/controllers/index.js:49-61; SRV/Web.config:17-22 | – |
| MOB-002 | The production base URL is hard-coded in the app: `http://40.87.1.47:9778/MobileService.asmx`, plain HTTP. Older URLs are commented out. | APP/alloy.js:93-98 | – |
| MOB-003 | Every HTTP call uses a 30 000 ms timeout (`Alloy.Globals.ConnectionTimeout`). No automatic retry exists; the retry code is commented out. | APP/alloy.js:102; APP/controllers/Visits.js:77 (`xhr.retries=0`), 245-267 (commented) | – |
| MOB-004 | Responses are the ASMX XML envelope `<string xmlns="http://tempuri.org/">…</string>`. The app takes `getElementsByTagName('string').item(0).textContent` and `JSON.parse`s it. Every WebMethod returns a **JSON-serialised string** inside the XML; `[ScriptService]` is not enabled, so the response is never raw JSON. | APP/controllers/index.js:90-94; API/MobServices/MobileService.cs:24-25 | – |
| MOB-005 | Auth headers sent on every call except Login: `Auth-Token` = `USER_SESSION.userToken`, `Auth-UserID` = `USER_SESSION.userId`, `MOBILE_APP-VERSION` = `Ti.App.version`. Login sends only `MOBILE_APP-VERSION`. | APP/alloy.js:108-110; APP/controllers/ProductDetails.js:139-141; index.js:59 | – |
| MOB-006 | Server header names are the constants `Auth-Token`, `Auth-UserID` and `MOBILE_APP-VERSION`. The sentinel responses are `"NOT_AUTHENTICATED"` and `"NOT_UPDATED"`. | API/MobServices/Identity/IdentityFactory.cs:20-25 | – |
| MOB-007 | **Version gate**: a request is accepted only if header `MOBILE_APP-VERSION` **exactly equals** (case-sensitive string compare) `appSettings["MOBILE_APP-VERSION"]`, currently `"2.0"`. The app version (`tiapp.xml <version>2.0`) is the value sent. | API/.../IdentityFactory.cs:81-89; SRV/Web.config:131; TIAPP:4 | – |
| MOB-008 | A version mismatch on any authenticated method returns `"NOT_AUTHENTICATED"`, not `"NOT_UPDATED"`. Only `Login` returns `"NOT_UPDATED"`. | API/.../MobileService.cs:76-92,108-121,136-147,210-237 | – |
| MOB-009 | `MobileService.APP_VERSION = 4` and `RetailAuditorMobileSettings.ini` (`APP-VERSION=4`) are **not used** by any check. `IniFile` is imported but never called. The real gate is the Web.config value. | API/.../MobileService.cs:31; SRV/RetailAuditorMobileSettings.ini; API/IniFile.cs | – |
| MOB-010 | **Token check is disabled**: `VerifyUserToken` always returns `true`, so identity comes solely from the `Auth-UserID` header. The intended rule was `UserManager.VerifyUserToken(userId,"MOBILE_AUTH",token)` (commented out). | API/.../IdentityFactory.cs:56-79 (line 67) | AspNetUsers (intended) |
| MOB-011 | The session token issued at login is the ASP.NET Identity user GUID: `userToken = user.Id`, which also equals `userId`. Token generation is commented out. | API/.../MobileService.cs:260-263 | AspNetUsers |
| MOB-012 | The employee for authenticated calls is resolved from `Auth-UserID` through `MOB_Login_GetEmployeeDataByUserId` (`employees.userSecId = @userId`). The first row is used. If no row exists, `Rows[0]` throws and the error is re-thrown, so the client gets an HTTP 500 SOAP fault. | API/.../IdentityFactory.cs:35-54; SP:MOB_Login_GetEmployeeDataByUserId | employees |
| MOB-013 | Responses are serialised with `NullPropertiesConverter`. Properties whose value is `null` are **omitted**. Properties marked `[ScriptIgnore]` are omitted. Empty collections are emitted as `[]`. Numeric zeros are emitted. | API/MobServices/NullPropertiesConverter.cs:16-29 | – |
| MOB-014 | The app keeps one global `USER_SESSION`, the parsed Login response, and persists it as JSON in `applicationDataDirectory/USER_IDENTITY/UserInfo.usr`. | APP/alloy.js:103,112-113; APP/controllers/index.js:99-108 | device FS |
| MOB-015 | **Auto-login**: on app start, if `USER_IDENTITY/UserInfo.usr` exists and the screen was not opened because of a `NOT_AUTHENTICATED` redirect, the app loads the stored session and goes straight to the visit plan without contacting the server. | APP/controllers/index.js:11-22 | device FS |
| MOB-016 | **Logout** (button on the visit-plan header) deletes the `USER_IDENTITY` directory recursively and terminates the Android activity. Pending `.vst` visit files are **not** deleted. | APP/controllers/Visits.js:268-271 | device FS |
| MOB-017 | When a list or structure call returns `"NOT_AUTHENTICATED"`, the app closes the current window and opens the login screen with `serverResponse=NOT_AUTHENTICATED`, which suppresses auto-login. The stored identity file is **not** deleted. | APP/controllers/Visits.js:118-128; ProductDetails.js:186-196 | – |
| MOB-018 | `GetProductsSurveyStructure` `NOT_AUTHENTICATED` handling is commented out in the Products tab, so an unauthenticated response is treated as data. | APP/controllers/QuantitiesFinish.js:169-194 | – |
| MOB-019 | The Android back button on the main visit-plan TabGroup exits the app (`activity.finish()`). The login window has `exitOnClose=true`. | APP/controllers/mainview.js:4-6; APP/views/index.xml | – |
| MOB-020 | The UI is Arabic-only and right-to-left. All user messages are hard-coded Arabic literals; there are no i18n string files (`i18n/` holds only `alloy_generated`). The app name label is "Retail Auditing". | APP/styles/*.tss; APP/../i18n | – |

### 2.2 Login

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-021 | The client rejects a login whose user name or password is empty after `trim()`, with the alert "برجاء ادخال اسم المستخدم وكلمة المرور بصورة صحيحة". No request is sent. | APP/controllers/index.js:24-36 | – |
| MOB-022 | The password field is masked (`passwordMask:true`). Hints are "اسم المستخدم" and "كلمه المرور". The button is labelled "دخول". The app version is displayed on the login screen. | APP/styles/index.tss:104,123-157; index.js:7 | – |
| MOB-023 | Server login succeeds iff all three hold: (a) `UserManager.Find(userName,password)` returns a user (ASP.NET Identity password hash); (b) that user has an employee row with a non-null, non-empty `employeeName`; (c) the version check passes. | API/.../MobileService.cs:244-268 | AspNetUsers, employees |
| MOB-024 | Login response precedence: credentials, employee and version all OK → employee JSON. Otherwise, if the version is wrong → `"NOT_UPDATED"`, even when the credentials are also wrong. Otherwise → `"NOT_AUTHENTICATED"`. | API/.../MobileService.cs:256-276 | – |
| MOB-025 | Valid credentials for a user with **no** employee row make `GetEmployeeDataByUserId` throw. The result is an HTTP 500, which the app shows as the *Connection Error* screen, not as an auth error. | API/.../IdentityFactory.cs:46,49-52; APP/controllers/index.js:64-82 | employees |
| MOB-026 | Login does **not** check `employees.isActive` or AspNetUsers lockout. Only the existence of the user and employee is checked. | SP:MOB_Login_GetEmployeeDataByUserId; MobileService.cs:253-256 | employees |
| MOB-027 | On successful login the server also issues an OWIN application cookie (`IdentityHelper.SignIn`, non-persistent). The mobile app never uses it. | API/.../MobileService.cs:258; API/IdentityModels.cs:48-54 | – |
| MOB-028 | App handling of the Login response: an employee object → save session and open the visit plan. `"NOT_UPDATED"` → alert "برجاء الرجوع الى المسئول لتحميل احدث اصدار من التطبيق". Anything else → alert "يوجد خطأ في أسم المستخدم أو كلمة المرور". A transport error → Connection Error screen (`currentWin=LoginPage`). | APP/controllers/index.js:64-120 | – |

### 2.3 Visit plan (list, grouping, counters)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-029 | The visit list is scoped to the employee resolved from `Auth-UserID` (MOB-012). The employeeId is never taken from a request parameter. | API/.../MobileService.cs:79 | employees |
| MOB-030 | A visit is listed iff all hold: `visits.employeeId=@emp`, `visits.isActive=1`, an inner-joined `visitDetails` row exists with `statusId<>3` (NULL status is excluded), and the joined `schedules` row has `monthNo = MONTH(GETDATE())` and `year = YEAR(GETDATE())` (server clock). | SP:MOB_Visits_SelectSummaryByOutletAndEmployee:19-26 | visits, visitDetails, statuses, schedules |
| MOB-031 | The list is built as City → Region → District → Outlet → Visit. Each level is a separate SP with the same eligibility filter: cities by employee; regions by city+employee; districts by region+employee; outlets by district+employee; visits by outlet+employee. A parent exists only if it has at least one eligible visit below it. | API/.../VisitsSummaryFactory.cs:21-149; SP:MOB_Visits_Select{Cities,Regions,Districts,Outlets,Summary}* | cities, regions, districts, outlets, visits |
| MOB-032 | No SP in the tree orders its rows, so the display order of cities, regions, districts, outlets and visits is unspecified (DB order). | same SPs | – |
| MOB-033 | Outlet rows carry `outletId, outletName, outletAddress, districtId, outletImagePath, outletTypeId, outletTypeName, chainId (ISNULL→0), chainName (ISNULL→'---')`. The outlet's chain is LEFT-joined, so outlets without a chain are allowed. | SP:MOB_Visits_SelectOutletsByDistrictAndEmployee:19-25 | outlets, outletTypes, chains |
| MOB-034 | Visit display strings: `assignedDateString = assignedDate.ToString("dd-MM-yyyy")`. `assignedTimeString = assignedDate.ToShortTimeString()` in the server culture, with "AM"→"صباحا" and "PM"→"مساءا". | API/.../VisitsSummaryFactory.cs:108-110 | visits |
| MOB-035 | Header counters (current schedule month and year, active visits of the employee): `totalVisitsCount = COUNT(visitDetails)` over all statuses; `remainingVisitsCount = COUNT` where `statusId!=3`, inner-joined to `statuses`. | SP:MOB_Visits_SelectTotalCounterByEmployee; SP:MOB_Visits_SelectRemainingCounterByEmployee | visitDetails, visits, schedules, statuses |
| MOB-036 | The app shows "اجمالى الزيارات:" = totalVisitsCount and "زيارات لم تتم:" = remainingVisitsCount. | APP/controllers/Visits.js:150-152; APP/styles/Visits.tss:799-924 | – |
| MOB-037 | Employee name label: if `employeeName.length > 13`, show only the first two space-separated words. If reading the name throws, alert "من فضلك قم بمراجعة اسمك وبياناتك مع مسئول النظام" and show "-----". **Defect:** names of 13 characters or fewer are never assigned, so the label is blank. | APP/controllers/Visits.js:35-50 | – |
| MOB-038 | Cities render as static headers. Each region renders as a collapsible header. On expand, its districts and outlet cards are built lazily. On collapse, they are destroyed. | APP/controllers/Visits.js:203-217; APP/lib/customViews/regionView.js:47-81 | – |
| MOB-039 | **One card per outlet**: for each outlet the app walks its visits and shows only the **first** visit that does not have a pending local `<visitId>.vst` file. The remaining visits of that outlet are not shown until the shown one is finished. | APP/controllers/visitOutletsListView.js:51-90 (break at 69) | device FS |
| MOB-040 | Visits that have a pending local `.vst` result (finished offline, not yet accepted by the server) are hidden from the plan, even though the server still returns them (`statusId<>3`). | APP/controllers/visitOutletsListView.js:60-68 | device FS |
| MOB-041 | Outlet card fields: name, address, sequence number (outlet index in the district list + 1), outlet type name, "تاريخ التكليف    "+assignedDateString, assignedTimeString, and the label "زيارة {visitFreqNo}". The label is shown only if the outlet has more than one listed visit or `visitFreqNo > 1`. | APP/controllers/visitOutletsListView.js:71-82 | – |
| MOB-042 | The app stores on the outlet object `visitId` (the selected visit) and `visitCount = index of that visit + 1`. `visitCount` is shown as "number" in the survey header. | APP/controllers/visitOutletsListView.js:85-87; ProductDetails.js:213 | – |
| MOB-043 | If the city list is empty, the loading indicator is hidden after 1 s and only the counters are shown. | APP/controllers/Visits.js:154,277-283 | – |
| MOB-044 | A visit-list transport error opens Connection Error with `currentWin=VisitsPage`. "Retry" reloads the visit plan. | APP/controllers/Visits.js:84-100; ConnectionError.js:19-24 | – |
| MOB-045 | `GetVisitsHeaderForSurveyor(employeeId)` exists server-side and is **not** called by the app. It performs no auth check. | API/.../MobileService.cs:150-161 | visits |

### 2.4 Starting a visit and GPS

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-046 | Tapping an outlet card: if `Ti.Geolocation.locationServicesEnabled` is false, the visit cannot start. The app shows "برجاء اتاحة خاصية تعريف الموقع لكي تتمكن من بدء الزيارة". | APP/controllers/visitOutletsListView.js:14,33 | – |
| MOB-047 | When location is enabled, the app sets `ACCURACY_BEST` and requests `getCurrentPosition` **asynchronously**; on success it stores lat/long in `Alloy.Globals.Coord_Lat/Long`. The app then fires `resetVisitsData`, which clears the 4 answer arrays, sets `visitId=0` and sets the coords to 0.0, and immediately opens the questionnaire. A GPS error is only logged and does not block the start. | APP/controllers/visitOutletsListView.js:14-31; APP/alloy.js:316-326 | – |
| MOB-048 | Opening an outlet resets `ValidatedBrandsArray` and `ValidatedManufacturersArray` (the lists of unsaved sections) to empty. | APP/controllers/visitOutletsListView.js:10-11 | – |
| MOB-049 | **Start visit**: the Manufacturers tab sends `visitId`, `startLatitude` and `startLongitude` (the current globals) to `startVisitAndGetManufacturerSurveyStructure`. The server runs `MOB_Visits_StartVisit`: `UPDATE visitDetails SET startTime=GETDATE(), startLatitude, startLongitude WHERE visitId`. | APP/controllers/ProductDetails.js:142; API/.../MobileService.cs:98-111; SP:MOB_Visits_StartVisit | visitDetails |
| MOB-050 | Start-visit is **not guarded**. Every re-open of the questionnaire, including Connection-Error "Retry", overwrites `startTime` and the start GPS. The visit status is **not** changed on start; it stays at its current value (default 1). | SP:MOB_Visits_StartVisit; ConnectionError.js:11-17 | visitDetails |
| MOB-051 | Start-visit DB errors are swallowed (`startVisit` always returns true), and the structure is still returned. | API/.../VisitsSummaryFactory.cs:162-177 | – |
| MOB-052 | Start coordinates are typically 0.0 or stale: `resetVisitsData` zeroes them and the async GPS callback may not have completed before the request is sent (MOB-047). | APP/controllers/visitOutletsListView.js:19-30; ProductDetails.js:142 | visitDetails.startLatitude/startLongitude |
| MOB-053 | The server receives GPS as C# `float` (single precision) in both `startVisit…` and `WriteVisitSurvey`, about 7 significant digits. `SurveyResultsFactory` parses them as `double`, but the stored end coordinates come from the `float` path. | API/.../MobileService.cs:98,218-220 | visitDetails, outlets |
| MOB-054 | The questionnaire is a TabGroup with tab 0 "المنتجات" (Products, `QuantitiesFinish`) and tab 1 "المصنعين" (Manufacturers, `ProductDetails`). Tab 1 is activated on open. Both tabs load their structure calls immediately. | APP/views/questionaire.xml; APP/controllers/questionaire.js:2 | – |
| MOB-055 | Android back inside the questionnaire asks "هل تريد الخروج من الزيارة؟ تنبيه: في حالة الخروج من الزيارة سيتم الغاء اي بيانات استطلاع محفوظة تخص هذه الزيارة !" with buttons نعم/لا. "Yes" closes the visit, and unsent in-memory answers are lost when the next outlet is opened. | APP/controllers/questionaire.js:26-41 | – |
| MOB-056 | Both survey tabs show a header with the outlet image, name, address, visit number (`visitCount`) and outlet type, plus a "انهاء الزيارة" button. The button is disabled until its tab's structure has loaded **and** contains at least one item. If a tab's list is empty, its finish button is never enabled. | APP/controllers/ProductDetails.js:207-237; QuantitiesFinish.js:89-94,171-183; views/*.xml (`enabled="false"`) | – |
| MOB-057 | A survey-structure transport error opens Connection Error with `currentWin=SurveyPage`. "Retry" re-creates the questionnaire, which calls start-visit again. | APP/controllers/ProductDetails.js:147-165; ConnectionError.js:11-17 | – |

### 2.5 Survey structure: manufacturer and cooler (server)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-058 | Survey type IDs are hard-coded: **1 = Manufacturer** (incl. cooler questions), **3 = Brand**, **4 = Product**. Survey 2 (coolers) is commented out. | API/.../ManufacturerSurveyFactory.cs:116-117; ProductSurveyFactory.cs:181,220 | surveys, surveysQuestions |
| MOB-059 | The question master for a survey comes from `MOB_LK_SelectQuestionsBySurvey(@surveyId)`: questions joined to `surveysQuestions` and `questionTypes`, ordered by `questionOrder`. It has **no** `isActive` filter on questions. | SP:MOB_LK_SelectQuestionsBySurvey | questions, surveysQuestions, surveys, questionTypes |
| MOB-060 | Choices are loaded **only** for `questionTypeId == 1` (MCQ) from `MOB_LK_SelectChoicesByQuestionId`: `choices` of the question's `choiceListId`, ordered `choiceOrder ASC`. Other types get `choices: []`. | API/.../ManufacturerSurveyFactory.cs:49-52,93-109; SP:MOB_LK_SelectChoicesByQuestionId | choices, choiceLists, questions |
| MOB-061 | A manufacturer is included for a visit iff `manufacturers.isActive='true'`, it is in a campaign linked to the visit (`campaignsManufacturers` ↔ `campaignsVisits.visitId`), and that campaign-manufacturer has at least one `campaignsManufacturersQuestions` row. | SP:MOB_ManuSurv_SelectManufacturers | manufacturers, campaignsManufacturers, campaignsVisits, campaignsManufacturersQuestions |
| MOB-062 | Manufacturer questions for (manufacturer, visit): active `manufacturersQuestions` of that manufacturer, in `surveysQuestions.surveyId=1` with `isCoolerQuestion=0`, and selected in the visit's campaign (`campaignsManufacturersQuestions`). They are ordered by `questionOrder`. A question is emitted only if it also exists in the survey-1 master (MOB-059). | SP:MOB_ManuSurv_SelectQuestionsByManufacturer; ManufacturerSurveyFactory.cs:123-135 | manufacturersQuestions, surveysQuestions, campaigns* |
| MOB-063 | Cooler questions for (manufacturer, visit): active `manufacturersQuestions` with `surveysQuestions.isCoolerQuestion=1` (the SP does **not** filter `surveyId`), selected in the visit campaign, ordered by `questionOrder`. They are kept only if present in the survey-1 master. | SP:MOB_ManuSurv_SelectCoolersQuestionsByManufacturer; ManufacturerSurveyFactory.cs:137-150 | same |
| MOB-064 | Each emitted question item carries `surveyQuestionId` (the PK of `manufacturersQuestions`, `brandsQuestions` or `productsQuestions`). **That ID, not `questionId`, is the answer key** that comes back in submissions (`Id`). | API/.../ManufacturerSurveyFactory.cs:132,146; ManufacturerFooter.js:173 | *Questions |
| MOB-065 | A manufacturer is returned even if it has zero manufacturer and zero cooler questions after filtering. The manufacturer list is not pruned. | API/.../ManufacturerSurveyFactory.cs:111-157 | – |
| MOB-066 | The DB column `manufacturers.logoImgPath` is returned by the SP, but the dataset maps a column `logoPath`, so `logoPath` is effectively empty (`""`). The app does not render logos; that code is commented out. | SP:MOB_ManuSurv_SelectManufacturers:17; API/MobileDataSet.xsd:167,1317; ManufacturerHeader.js:134-149 | manufacturers |

### 2.6 Survey structure: products and brands (server)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-067 | Product survey tree: Industry → Segment → Brand → Product. Pruning: an industry is kept only if it has at least 1 segment; a segment only if it has at least 1 brand; a brand if it has products **or** brand questions; a product only if it has at least 1 product question. | API/.../ProductSurveyFactory.cs:62-65,84-87,205,246 | – |
| MOB-068 | Industries and segments for a visit (`isActive=1`) are those reachable through `classifications` → `categories` → `products` → `brands` where **either** the product is in a visit campaign (`campaignsProducts` via `campaignsProductsQuestions`) **or** the brand is in a visit campaign (`campaignsBrands` via `campaignsBrandsQuestions`). The SP uses comma cross-joins with `productsQuestions` and `brandsQuestions`, so it returns nothing when either table is empty. | SP:MOB_ProdSurv_SelectIndustries; SP:MOB_ProdSurv_SelectSegments | industries, segments, classifications, categories, products, brands, campaigns* |
| MOB-069 | Brands per segment: `brands.isActive=1` with a product in that segment, where the product or the brand is in a visit campaign (same pattern as MOB-068). | SP:MOB_ProdSurv_SelectBrandsBySegment | brands, … |
| MOB-070 | Brand questions: active `brandsQuestions` of the brand in `surveyId=3`, selected in the visit campaign (`campaignsBrandsQuestions`), ordered by `questionOrder`. | SP:MOB_ProdSurv_SelectBrandsQuestionsByBrand | brandsQuestions, surveysQuestions, campaignsBrands* |
| MOB-071 | Products of a brand: `products.isActive='true'`, `brandId=@brand`, with at least one product question selected in a campaign that is linked to the visit **through the same product** (`campaignsProducts.productId`). Ordered by `categoryName`, then `packs.roundedSize`. | SP:MOB_ProdSurv_SelectProductsByBrand | products, categories, packs, packSizeUnits, packTypes, productsQuestions, campaignsProducts* |
| MOB-072 | Product questions: active `productsQuestions` of the product in `surveyId=4`, selected in the visit campaign, ordered by `questionOrder`. | SP:MOB_ProdSurv_SelectQuestionsByProduct | productsQuestions, surveysQuestions |
| MOB-073 | `sizeDisplayText = packSize + " " + sizeUnitLetters + " " + packTypeName` (e.g. "250 مل كانز"). `packSize` is a double formatted with server culture. | API/.../ProductSurveyFactory.cs:227 | packs, packSizeUnits, packTypes |
| MOB-074 | Each product carries `category {categoryId, categoryName}`. The app shows it as "الفئة". | API/.../ProductSurveyFactory.cs:248-251; productsViews/ProductsQuestions.js:85 | categories |
| MOB-075 | Products of a brand are fetched by `brandId` only, not by segment. A brand that appears under 2 segments shows the **same** products and questions twice, with duplicate `surveyQuestionId`s. | API/.../ProductSurveyFactory.cs:204,219 | – |

### 2.7 Question types and rendering (app)

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-076 | `questionTypeId` values: **1 MCQ / picker** (DB choices), **2 Yes/No**, **3 Numeric**, **4 Pricing / percentage** (e.g. "حصة الرف"), **5 Text**, **6 Comments**. | APP/lib/manufacturesViews/ManufacturerHeader.js:162-180; data.js sample (Q43/47 type 4 maxAnswer 100, Q73 type 6) | questionTypes |
| MOB-077 | Every picker (MCQ and Yes/No) has a leading **blank row** (`title:"", value:""`) that is selected by default. A blank selection counts as unanswered. | APP/lib/*/YesOrNo*.js; WidePicker*.js; PickerQuestionView.js | – |
| MOB-078 | Yes/No picker rows: `{title:"نعم", value:"Yes"}` and `{title:"لا", value:"No"}`. The answer is `value` = Arabic title and `valueEN` = English value. | APP/lib/manufacturesViews/YesOrNoQuestions.js:44-47 (same in brands, products, refrigerators) | – |
| MOB-079 | MCQ picker rows: `title = choiceText` (Arabic) → `value`; `value = choiceTextEN` → `valueEN`. | APP/lib/manufacturesViews/WidePickerQuestion.js:29-38 | choices |
| MOB-080 | Numeric input: a TextField with `KEYBOARD_NUMBER_PAD` and **maxLength 3**, so 0–999. | APP/lib/*/NumricQuestion*.js:27 | – |
| MOB-081 | Pricing input: a TextField with `KEYBOARD_NUMBER_PAD`. maxLength is **5** for brands and products, **3** for coolers. In the live manufacturer path, type 4 is rendered with the Numeric view (maxLength 3). | APP/lib/brandsViews/PricingQuestionView.js:27; productsViews/PricingQuestionView.js:21; refrigeratorsViews/PricingQuestionView.js:22; ManufacturerHeader.js:172-174 | – |
| MOB-082 | Text input: a TextField with the default keyboard and **maxLength 60**. It has `controlType TEXT_FIELD_CONTROL`, so it is validated and serialised **as a number** (MOB-093). Free text is effectively impossible. | APP/lib/*/TextQuestion*.js:27 | – |
| MOB-083 | Comments (type 6) render as a TextArea with hint "ملحوظات" and **no maxLength** in the manufacturer survey only. For brands, products and coolers, type 6 renders as a Text field (MOB-082). | APP/lib/manufacturesViews/CommentsQuestion.js:15-41; BrandHeader.js:203-205; ProductsQuestions.js:72-74; CoolersQuestions.js:59-61 | – |
| MOB-084 | In the live manufacturer header renderer, **type 5 (Text) renders nothing**: `case 5: break`, and the stale `thisView` from the previous iteration is re-added. (`ProductDetails.js` has an unused renderer that does support types 4 and 5.) | APP/lib/manufacturesViews/ManufacturerHeader.js:162-190; ProductDetails.js:239-308 (dead) | – |
| MOB-085 | `question.maxAnswer` is **never used** by the app. No upper-bound validation exists beyond maxLength. | grep APP/ (no use outside data.js) | questions.maxAnswer |
| MOB-086 | `dependQuestionId` is used **only for visual grouping** in the manufacturer survey. A thin separator is inserted before question *i* (*i*>0) when its `dependQuestionId` ≠ the current group-head questionId; that question then becomes the group head. The real dependency behaviour is hard-coded per questionId (MOB-101..105). | APP/lib/manufacturesViews/ManufacturerHeader.js:152-188 | questions.dependQuestionId |
| MOB-087 | In the manufacturer survey, questions are listed vertically in server order, and each row shows the manufacturer name. | APP/lib/manufacturesViews/*.js (`manuName` label) | – |
| MOB-088 | Brand questions render in one horizontal row, laid out right-to-left (iterated in reverse). The row is padded with empty cells to **3 columns**, so the layout assumes at most 3 brand questions. | APP/lib/brandsViews/BrandHeader.js:177-208 | – |
| MOB-089 | Each product renders as one horizontal row of 120 dp cells, right-to-left. Cell order: questions, then the switch "متواجد بالمنفذ", then "الحجم" = sizeDisplayText, then "الفئة" = categoryName. The row is padded to **7 question columns**, so the layout assumes at most 7 product questions. | APP/lib/productsViews/ProductsQuestions.js:38-89 | – |
| MOB-090 | Each cooler is one horizontal row of 120 dp cells, right-to-left. The row starts with a +/- icon cell and is padded to **8 question columns**, so the layout assumes at most 8 cooler questions. The cooler block has the title "ثلاجات". | APP/lib/refrigeratorsViews/CoolersQuestions.js:14-68 | – |
| MOB-091 | Coolers are repeatable. "+" on any cooler row appends a new cooler row with the same questions. "-" exists on every row except the first and removes that row. No maximum number of coolers is enforced. | APP/lib/refrigeratorsViews/IconView.js:60-89 | – |

### 2.8 Validation and answer assembly

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-092 | **Required (all survey levels)**: an answer is invalid if it is `''` (blank picker or empty field), except for Comments TextAreas, which are optional. Invalid question labels turn red (`#ff0000`); valid ones turn blue (`#0066CC`). | APP/lib/manufacturesViews/ManufacturerFooter.js:234-255; BrandFooter.js:238-261 | – |
| MOB-093 | **Numeric fields** (`TEXT_FIELD_CONTROL`: Numeric, Pricing, Text) are invalid if `parseFloat(value)` is NaN or < 0. The submitted value is `parseFloat(value)+''` (e.g. "007"→"7", "12abc"→"12"). Coolers submit a JSON **number** instead of a string. | ManufacturerFooter.js:158-161,206-209,236-237; BrandFooter.js:158-161,203-206,241-242 | – |
| MOB-094 | Only questions that pass validation are added to the answers array. Comments are added even when blank (`value:""`). | ManufacturerFooter.js:171-174 | – |
| MOB-095 | **Manufacturer Save** ("حفظ"): if at least one valid answer exists (manufacturer or cooler) and all flags are OK, the app fires `collectData` with `{visitId, manufacturersAnswers, coolersAnswers, brandsAnswers:null, productsAnswers:null}`. It then shows "تم الحفظ بنجاح", collapses the section, sets the header blue (`#0066CC`) with `isAnswered=true`, and removes the manufacturer from `ValidatedManufacturersArray`. | APP/lib/manufacturesViews/ManufacturerFooter.js:80-126 | – |
| MOB-096 | Manufacturer Save failure: the header turns red (`#FF0000`) and one alert concatenates the applicable messages: "برجاء ملء الحقول الفارغة بشكل صحيح"; "لا يمكن ادخال قيمة اكثر من صفر في وجهات الرف اذا كان المنتج غير متاح بالرف"; "برجاء مراجعة الارفف الفارغة و المخالفة بحيث لا يكونوا اكثر من اجمالي ارفف الثلاجة"; "برجاء التأكد من وجود ثلاجات لهذا المصنع بالمنفذ". | ManufacturerFooter.js:127-136 | – |
| MOB-097 | If **no** question in the section is valid (answers arrays empty), Save does nothing: no error message, no colour change. | ManufacturerFooter.js:93,137; BrandFooter.js:90 | – |
| MOB-098 | **Coolers depend on question 68**: cooler answers are validated and collected only when manufacturer question `questionId=68` is answered "نعم". Otherwise cooler rows are ignored entirely, neither validated nor sent. | ManufacturerFooter.js:88-91,319-329 | questions(68) |
| MOB-099 | Cooler numbering: each cooler row (`ROW_VIEW`) gets `coolerNo = 1..n` in on-screen order. Every cooler answer carries `coolerNo`. | ManufacturerFooter.js:184-233 | – |
| MOB-100 | **Cooler shelves rule**: let T = answer to Q52 (total shelves "الأرفف"), V = Q55 (violating shelves "الأرفف المخالفة"), E = Q57 (empty shelves "الأرفف الفارغة"). The cooler is invalid if T−V < 0 or T−V < E, i.e. it requires **V + E ≤ T**. An offending label turns pink (`#FF0080`). Questions are evaluated in `questionOrder` (52 before 55 before 57). | ManufacturerFooter.js:288-317 | questions(52,55,57) |
| MOB-101 | **Manufacturer-level availability rule is disabled**: `checkManufactureAvailabilityQuestion` (Q44/Q41 = "لا" ⇒ Q46/Q42 must not be > 0) is commented out, and `isAvailableValidated` is always true. | ManufacturerFooter.js:168,257-286 | – |
| MOB-102 | **Product availability rule**: within a product row, if Q44 (cold-shelf availability "متاح بالرف البارد") = "لا" then Q46 (cold-shelf faces "وجهات الرف البارد") must not be > 0. If Q41 (warm-shelf availability "متاح بالرف الدافىء") = "لا" then Q42 (warm-shelf faces) must not be > 0. A violation turns the label pink and shows "لا يمكن ادخال قيمة اكثر من صفر في وجهات الرف اذا كان المنتج غير متاح بالرف". | APP/lib/brandsViews/BrandFooter.js:209,263-299,133 | questions(41,42,44,46) |
| MOB-103 | **Auto-fill**: in a product row, choosing "لا" on Q41 sets Q42 to '0', and choosing "لا" on Q44 sets Q46 to '0'. | APP/lib/productsViews/YesOrNoQuestionView.js:51-80 | – |
| MOB-104 | **Product "available in outlet" switch** ("متواجد بالمنفذ", on="متواجد", off="غير متواجد", default **on**). Turning it **off**: Q41/Q44 are forced to "لا" (row 2) and locked; Q42/Q46 are forced to '0' and locked; every other question is deactivated (`isActive=false`) and cleared. Deactivated questions are neither validated nor submitted. | APP/lib/productsViews/SwitchView.js:45-69 | – |
| MOB-105 | Turning the availability switch back **on**: Q41/Q44 reset to blank and become editable; Q42/Q46 reset to '' and become editable; the other questions are re-activated. Their values are not restored. | APP/lib/productsViews/SwitchView.js:70-95 | – |
| MOB-106 | The availability switch state itself is **not** submitted as an answer. It is only inferable from Q41/Q44="لا" with no other answers. | BrandFooter.js:194-221 (switch not PICKER/TEXT, `isActive` undefined) | – |
| MOB-107 | **Brand Save**: validates the brand-question row and all product rows of the brand together. On success it fires `collectData` with `{brandsAnswers, productsAnswers, manufacturersAnswers:null, coolersAnswers:null}`, shows "تم الحفظ بنجاح", turns the header blue with `isAnswered=true`, collapses the section and removes the brand from `ValidatedBrandsArray`. On failure the header turns red and the app shows "برجاء ملء الحقول الفارغة بشكل صحيح" and/or the availability message. | APP/lib/brandsViews/BrandFooter.js:81-139 | – |
| MOB-108 | Brand picker answers are pushed **twice** when valid (once unconditionally, once after validation), so the brand answers contain duplicate `Id`s. | BrandFooter.js:150-171 | – |
| MOB-109 | **Re-answer**: tapping an answered (blue) manufacturer or brand header asks "لقد تم بالفعل حفظ اجابات الأستطلاع الخاص بـ {name} هل تريد اعادة الأجابة؟" (نعم/لا). "Yes" re-opens it with **blank** controls; previous answers are not pre-filled. The previous answers remain in the in-memory arrays, and a new save **appends** another entry. | APP/lib/manufacturesViews/ManufacturerHeader.js:68,213-231; BrandHeader.js:77,279-297; alloy.js:141-175 | – |
| MOB-110 | Collapsing an unsaved manufacturer or brand section destroys its controls, so unsaved input is lost. | ManufacturerHeader.js:71-80; BrandHeader.js:80-92 | – |
| MOB-111 | `collectData` accumulates entries in 4 arrays: `manufacturersSurveysArray` (`{manufacturersAnswers:[...]}`), `coolersSurveysArray` (`{coolersAnswers}`), `brandsSurveysArray` (`{brandsAnswers}`) and `productsSurveysArray` (`{productsAnswers}`). An entry is pushed only if its answers array is non-empty. `visitId` is captured when it is ≠ 0. | APP/alloy.js:141-175 | – |
| MOB-112 | The per-answer object is `{Id: surveyQuestionId, value: <Arabic/raw>, valueEN: <English/raw>}`. Coolers add `coolerNo`. For numeric answers `value == valueEN`. | ManufacturerFooter.js:173,220-224; BrandFooter.js:153-171,216-220 | – |

### 2.9 Finishing a visit

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-113 | **Finish gate**, the same on both tabs. Pressing "انهاء الزيارة" alerts "برجاء استكمال استطلاع المنتجات لــ :" + the list "segmentName - brandName" of unsaved brands, and alerts "برجاء استكمال استطلاع المصنعيين لــ :" + the unsaved manufacturer names. The finish confirmation opens only when **both** lists are empty **and** `ValidatedLocationService==true`. | APP/controllers/ProductDetails.js:51-107; QuantitiesFinish.js:34-87 | – |
| MOB-114 | Every manufacturer and every brand delivered by the server is **mandatory**. All of them are put in the "unsaved" lists on load, and each is removed only by a successful Save. | ProductDetails.js:225-228; QuantitiesFinish.js:258-261 | – |
| MOB-115 | Finish GPS: on each finish press, if location services are off → `ValidatedLocationService=false` and the alert "برجاء اتاحة خاصية تعريف الموقع لكي تتمكن من انهاء الزيارة". If on → async `getCurrentPosition`; on success it stores the coords and sets the flag true, on error it sets the flag false. The gate (MOB-113) is evaluated **before** the async callback, so it uses the previous flag value. A first press usually requires a second press, and the flag is never reset between visits. | ProductDetails.js:76-105; QuantitiesFinish.js:58-86 | – |
| MOB-116 | Finish confirmation screen: header "تنوية", text "الانتهاء من الزيارة", buttons "نعم" / "لا". "لا" closes the dialog. | APP/views/FinishMessage.xml; styles/FinishMessage.tss:54-137; FinishMessage.js:109-118 | – |
| MOB-117 | On "نعم": `finishVisit` assembles `visitResults = {manufacturersSurveys, coolersSurveys, brandsSurveys, productsSurveys, visitId, Latitude: Coord_Lat, Longitude: Coord_Long}`. | APP/alloy.js:177-187; FinishMessage.js:7 | – |
| MOB-118 | **Offline-first persistence**: before sending, the full JSON is written to `applicationDataDirectory/VISITS_RESULTS/{visitId}.vst` (the directory is created if missing). | FinishMessage.js:8-13 | device FS |
| MOB-119 | The app then POSTs `WriteVisitSurvey` with form fields `stVisitJSON` (the JSON string) and `visitId`. | FinishMessage.js:18-41 | – |
| MOB-120 | Response handling: `"Success"` → delete the `.vst` file. In every onload case, open a fresh visit plan and close the dialog. A `"Failed"` response shows **no** message, keeps the file, and the visit is then hidden from the plan (MOB-040). | FinishMessage.js:68-102 | device FS |
| MOB-121 | Transport error on finish → Connection Error (`currentWin=FinishMessagePage`). The "No" button is retitled "حفظ وخروج" with the note "* ملحوظة: في حالة الضغط مرتين على حفظ وخروج سيتم حفظ بيانات الزيارة داخليا و ارسالها لاحقا عند وجود اتصال". The data is already saved locally, so exiting keeps it for resend. | FinishMessage.js:44-65; ConnectionError.js:4-8,37-51 | – |
| MOB-122 | **Resend**: on `Ti.Network` `change` with `online==true`, if `VISITS_RESULTS` has files, each file `{visitId}.vst` is POSTed to `WriteVisitSurvey` (`visitId` comes from the file name) with the **current** session's headers. A file is deleted when the response is `"Success"`. Resend is **not** triggered at app start; that code is commented out. | APP/alloy.js:189-310; Visits.js:26-33 (commented) | device FS |
| MOB-123 | Connection Error screen: title "خطأ"; text "يوجد خطأ في الأتصال الخارجي برجاء التأكد من اعدادات الأتصال بالأنترنت واعادة المحاولة مرة أخرى"; buttons "اعادة المحاولة" (retry, routed by `currentWin`: SurveyPage → re-open questionnaire, VisitsPage → reload plan, LoginPage/FinishMessagePage → close) and "خروج" (terminate the app). Android back also terminates the app. | APP/controllers/ConnectionError.js:9-66; styles/ConnectionError.tss:55-159 | – |

### 2.10 Server-side persistence of answers and status

| ID | Rule | Legacy source | Data touched |
|---|---|---|---|
| MOB-124 | Before any auth check, `WriteVisitSurvey` deletes and rewrites `c:\temp\VisitResults.txt` with the raw request JSON (last request only). Errors there set `statusCode="Failed"`, but that value is overwritten later. | API/.../MobileService.cs:170-199 | server FS |
| MOB-125 | `SurveyResultsFactory.WriteVisitsSurvey` reads `visitId` (long), `Latitude`/`Longitude` (double) and the 4 arrays from the JSON. It writes sections in the order manufacturers → coolers → brands → products. The answer `visitId` comes from the **JSON body**. The status update uses the **form parameter** `visitId`. | API/MobServices/SurveyResults/SurveyResultsFactory.cs:46-66; MobileService.cs:214-220 | – |
| MOB-126 | Manufacturer answer: `MOB_Finish_WriteManufacturersSurveys(Id, visitId, value, valueEN)`, which INSERTs into `manufacturersSurveys` (`coolerEntityNo` NULL, `isCoolerAnswer` default 0). On any error, the CATCH block runs `UPDATE answer, answerEN WHERE surveyQuestionId AND visitId`. This acts as an **upsert, last write wins**. | SurveyResultsFactory.cs:68-101; SP:MOB_Finish_WriteManufacturersSurveys | manufacturersSurveys |
| MOB-127 | Cooler answer: `MOB_Finish_WriteCoolersSurveys(Id, visitId, value, valueEN, coolerNo, isCoolerAnswer=true)` INSERTs into `manufacturersSurveys` with `coolerEntityNo=coolerNo` and `isCoolerAnswer=1`. The CATCH UPDATE ignores `coolerEntityNo` (see defect D-12). | SurveyResultsFactory.cs:103-138; SP:MOB_Finish_WriteCoolersSurveys | manufacturersSurveys |
| MOB-128 | Brand answer: `MOB_Finish_WriteBrandsSurveys`. Product answer: `MOB_Finish_WriteProductsSurveys`. Both use the same INSERT-or-UPDATE pattern, keyed on (`surveyQuestionId`, `visitId`). | SurveyResultsFactory.cs:140-204; SP:MOB_Finish_WriteBrandsSurveys; SP:MOB_Finish_WriteProductsSurveys | brandsSurveys, productsSurveys |
| MOB-129 | Uniqueness: `manufacturersSurveys` UNIQUE(surveyQuestionId, visitId, coolerEntityNo); `brandsSurveys` and `productsSurveys` UNIQUE(surveyQuestionId, visitId). `answer` and `answerEN` are `NVARCHAR(255) NOT NULL`. | TBL:manufacturersSurveys; TBL:brandsSurveys; TBL:productsSurveys | – |
| MOB-130 | **No transaction**: each answer is a separate SP call on its own connection. Answers already written stay written if a later answer, section or the status update fails. | SurveyResultsFactory.cs (whole) | – |
| MOB-131 | Per-section error handling: an exception in one section (e.g. a NULL `valueEN` violating NOT NULL, a value longer than 255, a non-numeric `Id`, or a missing array) aborts the **rest of that section**. The exception is swallowed and the next section runs. | SurveyResultsFactory.cs:96-99,133-136,166-169,199-202 | – |
| MOB-132 | The overall `status` is a shared field that sections only ever set to `true`. The result is `true` if **any** section ever succeeded; an empty array also counts as success. A later failure never resets it to false. | SurveyResultsFactory.cs:39,94,131,164,197 | – |
| MOB-133 | After the answers are written, the visit is finished: `MOB_Finish_UpdateVisitStatus(visitId, statusId=3, lat, long)`. This sets `statusId=3`, `endTime=GETDATE()`, `endLatitude` and `endLongitude`, **only if** `statusId<>3`. | MobileService.cs:216-220; VisitsSummaryFactory.cs:179-194; SP:MOB_Finish_UpdateVisitStatus:13-15 | visitDetails |
| MOB-134 | Finishing **always overwrites the outlet master location**: `outlets.coord_Lat/coord_Long` = the finish GPS of this visit. This happens even if the visit was already finished, and even if the coords are 0. | SP:MOB_Finish_UpdateVisitStatus:17 | outlets |
| MOB-135 | Every finish call increments `visitDetails.remarks` as an integer counter (`ISNULL(remarks,0)+1`). Conversion errors are swallowed. This is a debug "submission count". | SP:MOB_Finish_UpdateVisitStatus:19-25 | visitDetails.remarks |
| MOB-136 | Status-update errors are swallowed, and `updateVisitsStatus` always returns true. | VisitsSummaryFactory.cs:179-194 | – |
| MOB-137 | Response: `"Success"` if the answers status (MOB-132) AND the status update are true; otherwise `"Failed"`. Any exception in JSON parsing or the `Latitude`/`Longitude` cast also gives `"Failed"`, possibly after answers were already saved. | MobileService.cs:212-233 | – |
| MOB-138 | Re-submitting an already-finished visit (resend or duplicate) re-upserts all answers (last write wins) and moves the outlet location again. The status and endTime are not changed. | SP:MOB_Finish_* | as above |
| MOB-139 | The visit status lifecycle used by mobile has only two states. The default is `visitDetails.statusId=1` (DB default). Finished is **3**, the only value mobile writes. Start-visit does not change the status. | TBL:visitDetails (`DF_visitDetails_statusId` = 1); SP:MOB_Finish_UpdateVisitStatus | visitDetails, statuses |
| MOB-140 | `WriteVisitSurvey`, `startVisit…` and `GetProductsSurveyStructure` do **not** verify that the `visitId` belongs to the calling employee. | MobileService.cs:98-148,165-238 | – |

---

## 3. API contracts

Common points for every method:
* Endpoint: `POST {base}/MobileService.asmx/{Method}`, body `application/x-www-form-urlencoded`.
* Response: `200 text/xml`. Body: `<?xml version="1.0" encoding="utf-8"?><string xmlns="http://tempuri.org/">{JSON}</string>`. The `{JSON}` is the output of `JavaScriptSerializer.Serialize(...)`, so strings come back quoted, e.g. `"Success"`.
* Unhandled server exceptions come back as HTTP 500, which the app treats as a connection error.

Headers (all methods except Login, GetDocument, TestService and GetVisitsHeaderForSurveyor):

| Header | Value | Server use |
|---|---|---|
| `Auth-Token` | `userToken` (= AspNetUsers.Id GUID) | ignored (always valid) |
| `Auth-UserID` | `userId` (AspNetUsers.Id GUID) | identifies the employee (GetVisitsListForSurveyor only) |
| `MOBILE_APP-VERSION` | e.g. `2.0` | must equal Web.config `MOBILE_APP-VERSION` |

### 3.1 `Login`
Request form fields: `userName` (string), `password` (string). Header: `MOBILE_APP-VERSION`.
Success response (fields with null values are omitted):
```json
{"employeeId":12,"employeeName":"أحمد صلاح محمد","userId":"5b884b57-6c69-42ee-bc5e-0a312295c823","userToken":"5b884b57-6c69-42ee-bc5e-0a312295c823"}
```
* `employeeId` long; `employeeName` string; `userId` string GUID; `userToken` string GUID. `supervisorId` (long?) is included only if non-null; it is never populated here.
* Failure responses: `"NOT_UPDATED"` or `"NOT_AUTHENTICATED"`. An unknown employee gives HTTP 500.

### 3.2 `GetVisitsListForSurveyor`
Request: no form fields; uses the headers. Response `visitsData`:
```json
{
  "cities":[{"cityId":2,"cityName":"الجيزة","regions":[
     {"regionId":13,"regionName":"الهرم","cityId":2,"districts":[
        {"districtId":45,"districtName":"شارع الهرم","regionId":13,"outlets":[
           {"outletId":1303,"outletName":"ال سعد للتجارة","outletAddress":"74ش/ الثلاثينى",
            "outletImagePath":"",
            "chain":{"chainId":0,"chainName":"---"},
            "outletType":{"outletTypeId":1,"outletTypeName":"سوبر ماركت"},
            "visits":[{"visitId":13,"outletId":1303,"visitFreqNo":1,
                       "assignedDateString":"01-06-2015","assignedTimeString":"1:03 صباحا"}]}]}]}]}],
  "visitsHeader":{"totalVisitsCount":35,"remainingVisitsCount":10}
}
```
Types: all `*Id`, `visitFreqNo` and the counts are long; the rest are strings. Omitted because null or `[ScriptIgnore]`: `cityNameEN`, `districtNameEN`, `district.remarks`, `chain.chainNameEN`, `chain.remarks`, `outletTelNo`, `outletFax`, `contactPerson`, `contactTelNo`, `contactEmail`, `grade`, and `outletImagePath` when null. The old client sample shows `"chain":{"chainId":-1,"chainName":" --- "}`. See Open Question Q-3.
Error: `"NOT_AUTHENTICATED"`.

### 3.3 `startVisitAndGetManufacturerSurveyStructure`
Request form fields: `visitId` (long), `startLatitude` (float), `startLongitude` (float). Side effect: MOB-049.
Response: an array of `manufacturer`:
```json
[{"manufacturerId":3,"manufacturerName":"المراعي","logoPath":"",
  "manufacturersQuestions":[
     {"surveyQuestionId":101,"manufacturerId":3,
      "question":{"questionId":68,"dependQuestionId":0,"questionShortText":"ثلاجات","questionTypeId":2,"maxAnswer":0,"choices":[]}},
     {"surveyQuestionId":102,"manufacturerId":3,
      "question":{"questionId":69,"dependQuestionId":0,"questionShortText":"مستوى خدمة مندوب المبيعات","questionTypeId":1,"maxAnswer":0,
                  "choices":[{"choiceId":35,"choiceText":"مقبول","choiceTextEN":"Acceptable"}]}}],
  "coolersQuestions":[
     {"surveyQuestionId":150,"manufacturerId":3,
      "question":{"questionId":52,"dependQuestionId":0,"questionShortText":"الأرفف","questionTypeId":3,"maxAnswer":0,"choices":[]}}]}]
```
`question.questionId`, `dependQuestionId` (long?, 0 = none), `questionTypeId` and `maxAnswer` (long?) are numbers. `manufacturerNameEN` and `remarks` are omitted when null. Error: `"NOT_AUTHENTICATED"`.

### 3.4 `GetProductsSurveyStructure`
Request form field: `visitId` (long). Response: an array of `industry`:
```json
[{"industryId":1,"industryName":"مشروبات","segments":[
   {"segmentId":3,"segmentName":"الألبان السائلة","industryId":1,"brands":[
      {"brandId":4,"brandName":"المراعي",
       "brandsQuestions":[{"surveyQuestionId":210,"brandId":4,"question":{"questionId":67,"dependQuestionId":0,"questionShortText":"الكمية المعروضة","questionTypeId":3,"maxAnswer":0,"choices":[]}}],
       "products":[{"productId":10,"category":{"categoryId":7,"categoryName":"حليب بالشيكولاتة"},"sizeDisplayText":"90 مل كارتون",
                    "productsQuestions":[{"surveyQuestionId":3301,"productId":10,"question":{"questionId":41,"dependQuestionId":0,"questionShortText":"متاح بالرف الدافىء","questionTypeId":2,"maxAnswer":0,"choices":[]}}]}]}]}]}]
```
Error: `"NOT_AUTHENTICATED"`, which the app does not handle (MOB-018).

### 3.5 `WriteVisitSurvey`
Request form fields: `stVisitJSON` (string, JSON below) and `visitId` (string parsed as long).
```json
{
 "manufacturersSurveys":[{"manufacturersAnswers":[{"Id":101,"value":"نعم","valueEN":"Yes"},{"Id":105,"value":"12","valueEN":"12"},{"Id":109,"value":"","valueEN":""}]}],
 "coolersSurveys":[{"coolersAnswers":[{"coolerNo":1,"Id":150,"value":8,"valueEN":8},{"coolerNo":2,"Id":150,"value":6,"valueEN":6}]}],
 "brandsSurveys":[{"brandsAnswers":[{"Id":210,"value":"20","valueEN":"20"}]}],
 "productsSurveys":[{"productsAnswers":[{"Id":3301,"value":"لا","valueEN":"No"},{"Id":3302,"value":"0","valueEN":"0"}]}],
 "visitId":13,
 "Latitude":30.0444196,
 "Longitude":31.2357116
}
```
* `Id` is a long (`surveyQuestionId`). `value`/`valueEN` are strings (cooler numerics are numbers, converted with `(string)`). `coolerNo` is a long.
* `visitId` is a number. `Latitude`/`Longitude` are numbers and **required**; a missing value gives `"Failed"`.
* Each `*Surveys` array may hold several entries, one per Save including re-saves, and may contain duplicate `Id`s.
Response: `"Success"` | `"Failed"` | `"NOT_AUTHENTICATED"`.

### 3.6 Unused / auxiliary methods (not called by the app)
| Method | Request | Response | Notes |
|---|---|---|---|
| `GetVisitsHeaderForSurveyor` | `employeeId` (long) | `{"totalVisitsCount":n,"remainingVisitsCount":n}` | **no auth / version check** |
| `TestService` | – | `Hello World` (plain string) | calls `VerifyAppVersion("dd")` |
| `GetDocument` | `DocumentName` (string) | base64 `byte[]` of `C:\DocumentDirectory\{DocumentName}.txt` | **path traversal, no auth** |

---

## 4. Stored procedures used by the mobile API

TableAdapter → SP mapping is from `API/MobileDataSet.xsd`. Every SP is called by name on the `RetailAuditorDB_R02` connection.

| SP | Called by | What it actually does |
|---|---|---|
| `MOB_Login_GetEmployeeDataByUserId(@userId)` | IdentityFactory.GetEmployeeDataByUserId | `SELECT employeeId, employeeName FROM employees WHERE userSecId=@userId`. No isActive filter. |
| `MOB_Visits_SelectCitiesByEmployee(@employeeId)` | VisitsSummaryFactory | DISTINCT cities reachable from the employee's visits with `visitDetails.statusId<>3`, `visits.isActive=1`, and schedule month/year = current GETDATE() month/year. |
| `MOB_Visits_SelectRegionsByCityAndEmployee(@cityId,@employeeId)` | same | Same filter, restricted to regions of `@cityId`. |
| `MOB_Visits_SelectDistrictsByRegionAndEmployee(@regionId,@employeeId)` | same | Same filter, districts of `@regionId`. |
| `MOB_Visits_SelectOutletsByDistrictAndEmployee(@districtID,@employeeId)` | same | Same filter, outlets of the district, with type and LEFT-joined chain. `ISNULL(chainId,0)` and `ISNULL(chainName,'---')` are **unnamed** columns. |
| `MOB_Visits_SelectSummaryByOutletAndEmployee(@outletId,@employeeId)` | same | Visits of the outlet/employee: `isActive='true'`, `statusId!=3`, inner join `statuses`, current schedule month/year. No ORDER BY. |
| `MOB_Visits_SelectTotalCounterByEmployee(@employeeId)` | GetVisitsHeader | `COUNT(visitDetails.visitId)` for active visits of the employee in the current schedule month/year, all statuses. |
| `MOB_Visits_SelectRemainingCounterByEmployee(@employeeId)` | GetVisitsHeader | Same as the total counter, plus `statusId!=3` and inner join `statuses`. |
| `MOB_Visits_StartVisit(@visitId,@latitude,@longitude)` | VisitsSummaryFactory.startVisit | `UPDATE visitDetails SET startTime=GETDATE(), startLatitude, startLongitude WHERE visitId`. Unconditional. |
| `MOB_Finish_UpdateVisitStatus(@visitId,@statusId,@latitude,@longitude)` | VisitsSummaryFactory.updateVisitsStatus | (1) `UPDATE visitDetails SET statusId, endTime=GETDATE(), endLatitude, endLongitude WHERE visitId AND statusId<>3`; (2) `UPDATE outlets SET coord_Lat/coord_Long` for the visit's outlet (always); (3) `remarks = int(remarks)+1` debug counter in TRY/CATCH. |
| `MOB_LK_SelectQuestionsBySurvey(@surveyId)` | Manufacturer/ProductSurveyFactory | Questions of the survey: `questionId, questionShortText, questionTypeId, ISNULL(dependQuestionId,0)` (unnamed), `questionTypeNameEN`, ordered by `questionOrder`. It does **not** return `maxAnswer` and does not filter isActive. |
| `MOB_LK_SelectChoicesByQuestionId(@questionId)` | GetQuestionChoices | Choices of the question's choice list (`questions.choiceListId`), ordered by `choiceOrder`. |
| `MOB_ManuSurv_SelectManufacturers(@visitId)` | ManufacturerSurveyFactory | DISTINCT active manufacturers in the visit's campaigns that have at least 1 campaign-manufacturer question. Returns `logoImgPath`, `isProvideCoolers`, etc. |
| `MOB_ManuSurv_SelectQuestionsByManufacturer(@manufacturerId,@visitId)` | same | Active manufacturer questions with surveyId=1, isCoolerQuestion=0, selected in the visit campaign, ordered by `questionOrder`. Returns `questionId, surveyQuestionId, questionOrder`. |
| `MOB_ManuSurv_SelectCoolersQuestionsByManufacturer(@manufacturerId,@visitId)` | same | Same as above with `isCoolerQuestion=1` and **no surveyId filter**. |
| `MOB_ProdSurv_SelectIndustries(@visitId)` | ProductSurveyFactory | DISTINCT active industries with a product or brand in the visit campaigns. Uses comma cross-joins with productsQuestions and brandsQuestions plus OR conditions. |
| `MOB_ProdSurv_SelectSegments(@visitId)` | same | Same as Industries, at segment level (active segments). Called once per industry and filtered in C#. |
| `MOB_ProdSurv_SelectBrandsBySegment(@segmentId,@visitId)` | same | Active brands of the segment whose product or brand is in a visit campaign. |
| `MOB_ProdSurv_SelectBrandsQuestionsByBrand(@brandId,@visitId)` | same | Active brand questions (surveyId=3) selected in the visit campaign, ordered by `questionOrder`. |
| `MOB_ProdSurv_SelectProductsByBrand(@brandId,@visitId)` | same | Active products of the brand that have at least 1 campaign product question for the visit. Returns pack size, unit letters, pack type and category. Ordered by `categoryName`, `roundedSize`. |
| `MOB_ProdSurv_SelectQuestionsByProduct(@productId,@visitId)` | same | Active product questions (surveyId=4) selected in the visit campaign, ordered by `questionOrder`. |
| `MOB_Finish_WriteManufacturersSurveys(@surveyQuestionId,@visitId,@answer,@answerEN)` | SurveyResultsFactory | TRY INSERT into `manufacturersSurveys`; CATCH UPDATE answer and answerEN by (surveyQuestionId, visitId). |
| `MOB_Finish_WriteCoolersSurveys(@surveyQuestionId,@visitId,@answer,@answerEN,@coolerNo,@isCoolerAnswer)` | SurveyResultsFactory | TRY INSERT with `coolerEntityNo` and `isCoolerAnswer`; CATCH UPDATE by (surveyQuestionId, visitId) **across all coolers**. |
| `MOB_Finish_WriteBrandsSurveys(...)` | SurveyResultsFactory | TRY INSERT into `brandsSurveys`; CATCH UPDATE by (surveyQuestionId, visitId). |
| `MOB_Finish_WriteProductsSurveys(...)` | SurveyResultsFactory | TRY INSERT into `productsSurveys`; CATCH UPDATE by (surveyQuestionId, visitId). |

`sp-usage.tsv` lists these as mobile, but nothing in the mobile code calls them: `BE_Outlet_SelectByID`, `BE_Visit_SelectAll`, `SelectAll*`, `Insert*`, `Update*`, `Delete*` (the default TableAdapter commands), `UpdateVisitStatus`, `SelectAllVisits` and `SelectAllQuestions`.

---

## 5. Known defects / security issues: do NOT carry over (keep the intent)

| # | Defect | Source | Business intent to keep |
|---|---|---|---|
| D-01 | `VerifyUserToken` always returns `true`; any caller can set `Auth-UserID` and act as any surveyor. | IdentityFactory.cs:67 | Authenticated surveyor session (JWT or similar) |
| D-02 | Token = user GUID (`userToken = user.Id`): static, non-expiring and guessable. | MobileService.cs:260 | Issued token on login |
| D-03 | `GetDocument` reads `C:\DocumentDirectory\` + user input: path traversal, no auth. | MobileService.cs:38-51 | Drop it; unused |
| D-04 | `WriteVisitSurvey` writes the raw payload to `c:\temp\VisitResults.txt` before auth; it is a race-prone debug artefact. | MobileService.cs:170-199 | Structured request logging, if needed |
| D-05 | `GetVisitsHeaderForSurveyor` has no auth and takes an arbitrary `employeeId`. | MobileService.cs:150-161 | Counters come from the token's employee |
| D-06 | No ownership check: any `visitId` can be started or written by any user (IDOR). | MobileService.cs:98-238 | Visit must belong to the caller and be in an open state |
| D-07 | A version mismatch on data calls returns `NOT_AUTHENTICATED` (misleading), and the app then shows the login page. | MobileService.cs:76-92 | Distinct "update required" response |
| D-08 | `sa` credentials and the DB IP are in `Web.config`; the app uses plain HTTP to a hard-coded IP. | Web.config:13-14; alloy.js:98 | Secret store and HTTPS |
| D-09 | HttpGet is enabled on the ASMX, so the password can be sent in a query string. | Web.config:19 | POST only |
| D-10 | No transaction around answers and status; partial writes are possible. `status` is true if any section succeeded. | SurveyResultsFactory.cs | Atomic "submit visit": all or nothing, idempotent |
| D-11 | The INSERT→CATCH→UPDATE upsert swallows **every** error (FK violations, truncation), so answers are lost silently. | SP:MOB_Finish_Write* | Explicit upsert (MERGE) with validation errors surfaced |
| D-12 | The cooler upsert's CATCH UPDATE ignores `coolerEntityNo`, so a resubmission overwrites all coolers' answers for that question with one value. | SP:MOB_Finish_WriteCoolersSurveys:34 | Key on (surveyQuestionId, visitId, coolerNo) |
| D-13 | Finishing overwrites `outlets.coord_Lat/Long` on every submission, including 0/0 or stale coords and re-submissions of finished visits. | SP:MOB_Finish_UpdateVisitStatus:17 | Possibly "learn outlet location from visit" (see Q-6) with accuracy and age checks |
| D-14 | `visitDetails.remarks` is abused as a submission counter. | SP:MOB_Finish_UpdateVisitStatus:19-25 | Audit or submission count column, if needed |
| D-15 | Start/finish GPS is passed as C# `float` (precision loss). | MobileService.cs:98,218 | Use double or decimal(9,6) |
| D-16 | The start GPS is mostly 0 or stale (async race and reset). The finish GPS gate uses the previous flag (async race), and the flag is never reset. | visitOutletsListView.js:19-30; ProductDetails.js:76-105 | Wait for a fresh fix before start and finish |
| D-17 | The resend loop's `onload` closure uses the shared `visitFileName`, so it may delete the wrong `.vst` file (data loss) or keep a sent one. | alloy.js:216-295 | Per-file resend with correct correlation |
| D-18 | Pending `.vst` files survive logout and are resent with the next user's headers. | Visits.js:268-271; alloy.js:246-248 | Outbox bound to the user |
| D-19 | A `"Failed"` submit is silent; the visit disappears from the plan and waits for a network-change event. | FinishMessage.js:82-92 | Show the error; retry policy |
| D-20 | Text and Comments questions outside the manufacturer survey are treated as numeric (`TEXT_FIELD_CONTROL` + parseFloat). The manufacturer type 5 is not rendered and re-adds the previous view. | TextQuestion*.js; ManufacturerHeader.js:175 | Proper free-text questions with a length limit |
| D-21 | `parseFloat` accepts "12abc"→12; no decimal keyboard; `maxAnswer` is never enforced. | ManufacturerFooter.js:160 | Strict numeric validation with max = `questions.maxAnswer` |
| D-22 | Brand picker answers are duplicated; re-saves append duplicate entries; re-answer does not pre-fill. | BrandFooter.js:153-171; alloy.js:141-175 | One answer per (surveyQuestionId[, coolerNo]); edit existing |
| D-23 | A brand under two segments repeats the same products (products are queried by brand only). | ProductSurveyFactory.cs:219 | Products by brand **and** segment |
| D-24 | `MOB_LK_SelectQuestionsBySurvey` does not return `maxAnswer`, and returns `dependQuestionId` as an unnamed column, so both likely arrive as default 0 (dataset default). The outlet `chainId`/`chainName` columns are unnamed too, and `logoImgPath` ≠ `logoPath`. | SP and xsd mappings | Return named columns |
| D-25 | An employee name of 13 characters or fewer displays blank. | Visits.js:35-50 | Show the name and truncate long names |
| D-26 | Every survey call re-runs question and choice lookups per brand, product and segment (N+1 queries). | ProductSurveyFactory.cs:181,220 | Single query |
| D-27 | A server `NOT_AUTHENTICATED` on products is ignored by the app. A user without an employee row gets a 500 that is shown as a connection error. | QuantitiesFinish.js:185-194; IdentityFactory.cs:46 | Consistent error handling |
| D-28 | `questions.isActive` is not filtered in the survey master, and `employees.isActive` is not checked at login. | SP:MOB_LK_SelectQuestionsBySurvey; SP:MOB_Login_* | Respect active flags |
| D-29 | Business rules depend on hard-coded questionIds 41/42/44/46 (shelf availability and faces), 52/55/57 (cooler shelves) and 68 (coolers present). | ManufacturerFooter.js; BrandFooter.js; SwitchView.js; YesOrNoQuestionView.js | Model them as configurable question roles or dependency rules |
| D-30 | Layout caps (3 brand questions, 7 product questions, 8 cooler questions) are implicit in padding code and not enforced. | BrandHeader.js:177; ProductsQuestions.js:46; CoolersQuestions.js:31 | Explicit `MOBILE_MAX_*` limits, if desired (see Q-1) |

---

## 6. Open questions for the business owner

| # | Question |
|---|---|
| Q-1 | No `MOBILE_MAX_COOLERS`, `MOBILE_MAX_PRODUCTS` or `MOBILE_MAX_BRANDS` constants exist anywhere in the legacy server, app or DB (`settings` table has no seed data). The only implicit limits are the layout paddings (3 brand questions, 7 product questions, 8 cooler questions) and an unlimited number of coolers. What limits should the new system enforce? |
| Q-2 | What are the statuses besides 1 (default) and 3 (finished)? Should "started" (startTime set) become a real status, and should starting be blocked after finish? |
| Q-3 | The live DB SP returns unnamed columns for `dependQuestionId`, `chainId` and `chainName`, and omits `maxAnswer`. Do production devices actually receive `dependQuestionId`/`maxAnswer`=0 and `chainName`=""? The old sample (`data.js`) shows real values (e.g. Q42 depends on Q41, maxAnswer 50/100/999, chainId -1 " --- "). Should the new system honour `maxAnswer` and `dependQuestionId` as validation and visibility rules? |
| Q-4 | In the old sample, question 68 is "نوع التعامل" (MCQ), but the code treats Q68 = "نعم" as "outlet has coolers". What is the current meaning of Q68? Should the cooler-presence trigger be configurable per manufacturer (`manufacturers.isProvideCoolers` exists but is unused)? |
| Q-5 | The manufacturer-level shelf-availability check (Q44/Q41 vs Q46/Q42) is disabled, and only the product-level check is active. Is that intentional? |
| Q-6 | Should completing a visit overwrite the outlet's master coordinates? If yes, what accuracy and validity rules apply (e.g. never 0/0, first visit only, needs approval)? |
| Q-7 | Visits are limited to the current schedule month and year by server clock. Should overdue visits from previous months still appear? Should `visits.deadlineDate` (unused) be enforced? |
| Q-8 | Should every campaign manufacturer and brand stay mandatory before finishing, including ones with zero questions? Should an empty manufacturer or product list still allow finishing? Today the finish button never enables on an empty tab. |
| Q-9 | Should the "available in outlet" product switch be persisted as its own answer? Today it is only implied by Q41/Q44 = "لا". |
| Q-10 | Should a resubmission of an already-finished visit be allowed to change answers? Today answers are overwritten, but status and end time are not. |
| Q-11 | Should Text (type 5) and Comments (type 6) be free text for brands, products and coolers? Should Pricing (type 4) allow decimals, and up to what maximum (5 vs 3 characters today)? |
| Q-12 | Should the app support the English values (`valueEN`, `choiceTextEN`) in the UI, or stay Arabic-only? |
| Q-13 | How long may a device keep unsent visits offline, and should the server reject submissions after a cut-off? |
| Q-14 | Brands that span multiple segments: should products be shown once (per brand) or per segment? |
