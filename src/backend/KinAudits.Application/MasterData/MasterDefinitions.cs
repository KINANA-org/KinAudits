using KinAudits.Application.Common;
using KinAudits.Domain.Entities;

namespace KinAudits.Application.MasterData;

/// <summary>
/// Every legacy admin list/add/update page (docs/business-rules/02-admin-master-data.md) as a definition.
/// Defects listed in §5 of that document are not reproduced; the intent is kept (noted per entity).
/// </summary>
public static class MasterDefinitions
{
    private const string DupAr = "الاسم بالعربية مسجل من قبل";
    private const string DupEn = "الاسم بالإنجليزية مسجل من قبل";
    private const string DupArEn = "The Arabic name already exists.";
    private const string DupEnEn = "The English name already exists.";

    private static FieldDef Ar(string name, int max = 255) => new(name, FieldType.Text, "الاسم بالعربية", "Arabic name") { Required = true, MaxLength = max, InList = true };
    private static FieldDef En(string name, int max = 255) => new(name, FieldType.Text, "الاسم بالإنجليزية", "English name") { Required = true, MaxLength = max, InList = true };
    private static FieldDef Remarks() => new("remarks", FieldType.Multiline, "ملاحظات", "Remarks") { MaxLength = 255 };
    private static FieldDef Ref(string name, string label, string labelEn, string lookup, string display, bool required = true) =>
        new(name, FieldType.Lookup, label, labelEn) { Required = required, Lookup = lookup, Display = display, InList = true, Filter = true };

    private static UniqueRule[] Names(string ar, string en, params string[] scope) =>
    [
        new(Camel(ar), [ar, .. scope], DupAr, DupArEn),   // THROW 50000
        new(Camel(en), [en, .. scope], DupEn, DupEnEn),   // THROW 60000
    ];

    private static string Camel(string s) => char.ToLowerInvariant(s[0]) + s[1..];

    public static IReadOnlyList<MasterEntity> All { get; } = Build();

    private static List<MasterEntity> Build() =>
    [
        // ---------------------------------------------------------------- geography (MD-021..044)
        new MasterEntity<City>("cities", "المحافظات", "Cities", nameof(City.CityId),
            Ar("cityName", 50), En("cityNameEn", 50), Remarks())
        {
            Group = "outlets", SearchProperties = ["CityName", "CityNameEn"], Unique = Names("CityName", "CityNameEn"),
            LookupSelector = x => new LookupItem(x.CityId, x.CityName, x.CityNameEn),
            LookupActiveOnly = false, // MD-270: BindCity lists all cities
        },
        new MasterEntity<Region>("regions", "الأحياء", "Regions", nameof(Region.RegionId),
            Ref("cityId", "المحافظة", "City", "cities", "City.CityName"),
            Ar("regionName"), En("regionNameEn"), Remarks())
        {
            Group = "outlets", SearchProperties = ["RegionName", "RegionNameEn"], Unique = Names("RegionName", "RegionNameEn"), // MD-032: global
            ParentProperty = "CityId", ParentField = "cityId",
            LookupSelector = x => new LookupItem(x.RegionId, x.RegionName, x.RegionNameEn),
        },
        new MasterEntity<District>("districts", "المناطق", "Districts", nameof(District.DistrictId),
            Ref("cityId", "المحافظة", "City", "cities", "Region.City.CityName") with { Path = "Region.CityId", Virtual = true },
            Ref("regionId", "الحي", "Region", "regions", "Region.RegionName") with { DependsOn = "cityId" },
            Ar("districtName"), En("districtNameEn"), Remarks())
        {
            Group = "outlets", SearchProperties = ["DistrictName", "DistrictNameEn"], Unique = Names("DistrictName", "DistrictNameEn"),
            ParentProperty = "RegionId", ParentField = "regionId",
            LookupSelector = x => new LookupItem(x.DistrictId, x.DistrictName, x.DistrictNameEn),
        },
        new MasterEntity<Chain>("chains", "السلاسل", "Chains", nameof(Chain.ChainId),
            Ar("chainName"), En("chainNameEn"), Remarks())
        {
            Group = "outlets", SearchProperties = ["ChainName", "ChainNameEn"], Unique = Names("ChainName", "ChainNameEn"),
            BaseFilter = x => x.ChainId != -1, // MD-157: sentinel "no chain" row
            LookupSelector = x => new LookupItem(x.ChainId, x.ChainName, x.ChainNameEn),
        },
        new MasterEntity<Outlet>("outlets", "منافذ التجزئة", "Outlets", nameof(Outlet.OutletId),
            Ar("outletName"), En("outletNameEn") with { Required = true },
            Ref("outletTypeId", "نوع المنفذ", "Outlet type", "outlet-types", "OutletType.OutletTypeName"),
            Ref("chainId", "السلسلة", "Chain", "chains", "Chain.ChainName", required: false),
            Ref("cityId", "المحافظة", "City", "cities", "District.Region.City.CityName") with { Path = "District.Region.CityId", Virtual = true },
            Ref("regionId", "الحي", "Region", "regions", "District.Region.RegionName") with { Path = "District.RegionId", Virtual = true, DependsOn = "cityId", InList = false },
            Ref("districtId", "المنطقة", "District", "districts", "District.DistrictName") with { DependsOn = "regionId" },
            new FieldDef("outletAddress", FieldType.Text, "العنوان", "Address") { Required = true, MaxLength = 255 },
            new FieldDef("outletTelNo", FieldType.Phone, "التليفون", "Telephone") { MaxLength = 255 },
            new FieldDef("outletFax", FieldType.Phone, "الفاكس", "Fax") { MaxLength = 255 },
            new FieldDef("contactPerson", FieldType.Text, "مسئول الاتصال", "Contact person") { MaxLength = 255 },
            new FieldDef("contactTelNo", FieldType.Phone, "تليفون مسئول الاتصال", "Contact telephone") { MaxLength = 255 },
            new FieldDef("contactEmail", FieldType.Email, "بريد مسئول الاتصال", "Contact e-mail") { MaxLength = 255 },
            // MD-162 fix: decimal GPS coordinates; empty = unknown (NULL) instead of −1.
            new FieldDef("coordLat", FieldType.Number, "خط العرض", "Latitude"),
            new FieldDef("coordLong", FieldType.Number, "خط الطول", "Longitude"),
            new FieldDef("grade", FieldType.Text, "التصنيف", "Grade") { MaxLength = 1, Pattern = "^[A-Da-d]$", Default = "A" }, // MD-163
            new FieldDef("creationDate", FieldType.Date, "تاريخ الإنشاء", "Created") { ReadOnly = true, InList = true },
            Remarks())
        {
            Group = "outlets", SearchProperties = ["OutletName", "OutletNameEn"],
            Unique = Names("OutletName", "OutletNameEn", "DistrictId"), // MD-161: unique per district
            ParentProperty = "DistrictId", ParentField = "districtId",
            LookupSelector = x => new LookupItem(x.OutletId, x.OutletName, x.OutletNameEn),
            BeforeSave = c =>
            {
                // MD-165 fix: creator = the user who created it, kept on update; MD-166 creation date.
                if (c.IsNew) { c.Entity.CreatorUserId = c.User.UserId; c.Entity.CreationDate = c.Clock.Now; }
                return Task.CompletedTask;
            },
            AfterSave = c => c.IsNew ? CatalogRules.AssignOutletSegmentsAsync(c.Db, c.Entity, c.Ct) : Task.CompletedTask,
        },

        // ---------------------------------------------------------------- product hierarchy (MD-050..087)
        new MasterEntity<Industry>("industries", "المجالات", "Industries", nameof(Industry.IndustryId),
            Ar("industryName"), En("industryNameEn"), Remarks())
        {
            Group = "catalog", SearchProperties = ["IndustryName", "IndustryNameEn"], Unique = Names("IndustryName", "IndustryNameEn"),
            LookupSelector = x => new LookupItem(x.IndustryId, x.IndustryName, x.IndustryNameEn), LookupActiveOnly = false,
        },
        new MasterEntity<Segment>("segments", "القطاعات", "Segments", nameof(Segment.SegmentId),
            Ref("industryId", "المجال", "Industry", "industries", "Industry.IndustryName"),
            Ar("segmentName"), En("segmentNameEn"),
            // MD-060/061: legacy always stored true; the flag is now editable, defaulting to the legacy value.
            new FieldDef("storedInCoolers", FieldType.Bool, "يحفظ في الثلاجات", "Stored in coolers") { Default = true, InList = true },
            Remarks())
        {
            Group = "catalog", SearchProperties = ["SegmentName", "SegmentNameEn"], Unique = Names("SegmentName", "SegmentNameEn"),
            ParentProperty = "IndustryId", ParentField = "industryId",
            LookupSelector = x => new LookupItem(x.SegmentId, x.SegmentName, x.SegmentNameEn),
        },
        new MasterEntity<Classification>("classifications", "التصنيفات", "Classifications", nameof(Classification.ClassificationId),
            Ref("industryId", "المجال", "Industry", "industries", "Segment.Industry.IndustryName") with { Path = "Segment.IndustryId", Virtual = true },
            Ref("segmentId", "القطاع", "Segment", "segments", "Segment.SegmentName") with { DependsOn = "industryId" },
            Ar("classificationName"), En("classificationNameEn"), Remarks())
        {
            Group = "catalog", SearchProperties = ["ClassificationName", "ClassificationNameEn"], Unique = Names("ClassificationName", "ClassificationNameEn"),
            ParentProperty = "SegmentId", ParentField = "segmentId",
            LookupSelector = x => new LookupItem(x.ClassificationId, x.ClassificationName, x.ClassificationNameEn),
        },
        new MasterEntity<Category>("categories", "الفئات", "Categories", nameof(Category.CategoryId),
            Ref("industryId", "المجال", "Industry", "industries", "Classification.Segment.Industry.IndustryName") with { Path = "Classification.Segment.IndustryId", Virtual = true },
            Ref("segmentId", "القطاع", "Segment", "segments", "Classification.Segment.SegmentName") with { Path = "Classification.SegmentId", Virtual = true, DependsOn = "industryId" },
            Ref("classificationId", "التصنيف", "Classification", "classifications", "Classification.ClassificationName") with { DependsOn = "segmentId" },
            Ar("categoryName"), En("categoryNameEn"),
            new FieldDef("categoryShortName", FieldType.Text, "الاسم المختصر", "Short name") { Required = true, MaxLength = 30 }, // MD-082
            Remarks())
        {
            Group = "catalog", SearchProperties = ["CategoryName", "CategoryNameEn"], Unique = Names("CategoryName", "CategoryNameEn"),
            ParentProperty = "Classification.SegmentId", ParentField = "segmentId", LookupActiveOnly = false, // MD-272
            LookupSelector = x => new LookupItem(x.CategoryId, x.CategoryName, x.CategoryNameEn),
            // MD-084: category rename → product names (only the products of this category).
            AfterSave = c => c.IsNew ? Task.CompletedTask
                : CatalogRules.RegenerateProductNamesAsync(c.Db, c.Db.Set<Product>().Where(p => p.CategoryId == c.Entity.CategoryId), c.Ct),
        },
        new MasterEntity<Manufacturer>("manufacturers", "المصنعين", "Manufacturers", nameof(Manufacturer.ManufacturerId),
            Ar("manufacturerName"), En("manufacturerNameEn"),
            new FieldDef("isProvideCoolers", FieldType.Bool, "يوفر ثلاجات", "Provides coolers") { Default = false, InList = true },
            new FieldDef("logoImgPath", FieldType.Text, "مسار الشعار", "Logo path") { MaxLength = 255 }, // MD-094 fix: no longer cleared
            Remarks())
        {
            Group = "catalog", SearchProperties = ["ManufacturerName", "ManufacturerNameEn"], Unique = Names("ManufacturerName", "ManufacturerNameEn"),
            LookupSelector = x => new LookupItem(x.ManufacturerId, x.ManufacturerName, x.ManufacturerNameEn), LookupActiveOnly = false,
            AfterSave = c => c.IsNew ? CatalogRules.LinkManufacturerQuestionsAsync(c.Db, c.Entity, c.Ct) : Task.CompletedTask, // MD-092/093
        },
        new MasterEntity<Brand>("brands", "الأسماء التجارية", "Brands", nameof(Brand.BrandId),
            Ref("manufacturerId", "المصنع", "Manufacturer", "manufacturers", "Manufacturer.ManufacturerName"),
            Ref("industryId", "المجال", "Industry", "industries", "Segment.Industry.IndustryName") with { Path = "Segment.IndustryId", Virtual = true, InList = false, Filter = false },
            Ref("segmentId", "القطاع", "Segment", "segments", "Segment.SegmentName") with { DependsOn = "industryId" }, // MD-100 fix: required
            Ar("brandName"), En("brandNameEn"), Remarks())
        {
            Group = "catalog", SearchProperties = ["BrandName", "BrandNameEn"], Unique = Names("BrandName", "BrandNameEn"), // MD-101: global
            ParentProperty = "ManufacturerId", ParentField = "manufacturerId",
            LookupSelector = x => new LookupItem(x.BrandId, x.BrandName, x.BrandNameEn),
            AfterSave = c => c.IsNew
                ? CatalogRules.LinkBrandQuestionsAsync(c.Db, c.Entity, c.Ct)                                                      // MD-102
                : CatalogRules.RegenerateProductNamesAsync(c.Db, c.Db.Set<Product>().Where(p => p.BrandId == c.Entity.BrandId), c.Ct), // MD-111
        },
        new MasterEntity<Product>("products", "المنتجات", "Products", nameof(Product.ProductId),
            Ref("manufacturerId", "المصنع", "Manufacturer", "manufacturers", "Brand.Manufacturer.ManufacturerName") with { Path = "Brand.ManufacturerId", Virtual = true },
            Ref("brandId", "الاسم التجاري", "Brand", "brands", "Brand.BrandName") with { DependsOn = "manufacturerId" },
            Ref("segmentId", "القطاع", "Segment", "segments", "Category.Classification.Segment.SegmentName") with { Path = "Category.Classification.SegmentId", Virtual = true, InList = false },
            Ref("categoryId", "الفئة", "Category", "categories", "Category.CategoryName") with { DependsOn = "segmentId" },
            Ref("packId", "العبوة", "Pack", "packs", "Pack.PackSize") with { InList = false, Filter = false },
            new FieldDef("productName", FieldType.Text, "اسم المنتج", "Product name") { ReadOnly = true, InList = true, Hint = "يتم توليده تلقائياً" },
            new FieldDef("productNameEn", FieldType.Text, "Product name (EN)", "Product name (EN)") { ReadOnly = true },
            new FieldDef("productAlias", FieldType.Text, "الاسم المستعار", "Alias") { ReadOnly = true },
            Remarks())
        {
            Group = "catalog", SearchProperties = ["ProductName", "ProductNameEn", "ProductAlias"],
            // MD-123: (brand, pack, category) is unique.
            Unique = [new UniqueRule("packId", ["BrandId", "PackId", "CategoryId"], "هذا المنتج مسجل من قبل لنفس الاسم التجاري والفئة والعبوة", "This brand/category/pack product already exists.")],
            ParentProperty = "BrandId", ParentField = "brandId",
            LookupSelector = x => new LookupItem(x.ProductId, x.ProductName ?? "", x.ProductNameEn),
            // MD-106/107/112: names are generated; MD-125 fix: editing no longer forces active / clears remarks.
            BeforeSave = async c =>
            {
                var brand = await c.Db.Set<Brand>().FindAsync([c.Entity.BrandId], c.Ct) ?? throw new NotFoundException("Brand", c.Entity.BrandId);
                var category = await c.Db.Set<Category>().FindAsync([c.Entity.CategoryId], c.Ct) ?? throw new NotFoundException("Category", c.Entity.CategoryId);
                var pack = await c.Db.Set<Pack>().FindAsync([c.Entity.PackId], c.Ct) ?? throw new NotFoundException("Pack", c.Entity.PackId);
                var unit = await c.Db.Set<PackSizeUnit>().FindAsync([pack.SizeUnitId], c.Ct);
                var type = await c.Db.Set<PackType>().FindAsync([pack.PackTypeId], c.Ct);
                CatalogRules.ApplyName(c.Entity, brand, category, pack, unit!, type!);
            },
            AfterSave = c => c.IsNew ? CatalogRules.LinkProductQuestionsAsync(c.Db, c.Entity, c.Ct) : Task.CompletedTask, // MD-124
        },

        // ---------------------------------------------------------------- packs (MD-140..153)
        new MasterEntity<Pack>("packs", "العبوات", "Packs", nameof(Pack.PackId),
            // MD-127 fix: fractional sizes (0.5 L) are allowed.
            new FieldDef("packSize", FieldType.Number, "الحجم", "Size") { Required = true, InList = true },
            Ref("sizeUnitId", "وحدة التعبئة", "Size unit", "pack-units", "SizeUnit.SizeUnitName"),
            Ref("packTypeId", "نوع التعبئة", "Pack type", "pack-types", "PackType.PackTypeName"),
            Ref("packUseId", "الاستخدام", "Use", "pack-uses", "PackUse.PackUseName"),
            new FieldDef("roundedSize", FieldType.Number, "الحجم المعياري", "Normalised size") { ReadOnly = true, InList = true }, // MD-141
            Remarks())
        {
            Group = "catalog", HasActive = true,
            Unique = [new UniqueRule("packSize", ["PackSize", "SizeUnitId", "PackTypeId", "PackUseId"], "لقد تم اضافة هذه العبوة من قبل", "This pack already exists.")], // MD-142
            LookupSelector = x => new LookupItem(x.PackId,
                x.PackSize.ToString() + " " + x.SizeUnit.SizeUnitLetters + " " + x.PackType.PackTypeName + " - " + x.PackUse.PackUseName,
                x.PackSize.ToString() + " " + x.SizeUnit.SizeUnitLettersEn + " " + x.PackType.PackTypeNameEn + " - " + x.PackUse.PackUseNameEn),
            BeforeSave = c => CatalogRules.ComputeRoundedSizeAsync(c.Db, c.Entity, c.Ct),
            AfterSave = c => c.IsNew ? Task.CompletedTask
                : CatalogRules.RegenerateProductNamesAsync(c.Db, c.Db.Set<Product>().Where(p => p.PackId == c.Entity.PackId), c.Ct), // MD-143
        },
        new MasterEntity<PackType>("pack-types", "انواع التعبئة", "Pack types", nameof(PackType.PackTypeId),
            Ar("packTypeName"), En("packTypeNameEn"), Remarks())
        {
            Group = "catalog", SearchProperties = ["PackTypeName", "PackTypeNameEn"], Unique = Names("PackTypeName", "PackTypeNameEn"),
            LookupSelector = x => new LookupItem(x.PackTypeId, x.PackTypeName, x.PackTypeNameEn),
            AfterSave = c => c.IsNew ? Task.CompletedTask
                : CatalogRules.RegenerateProductNamesAsync(c.Db, c.Db.Set<Product>().Where(p => p.Pack.PackTypeId == c.Entity.PackTypeId), c.Ct), // MD-147
        },
        new MasterEntity<PackSizeUnit>("pack-units", "وحدات التعبئة", "Pack size units", nameof(PackSizeUnit.SizeUnitId),
            Ar("sizeUnitName"), En("sizeUnitNameEn"),
            // MD-150 fix: letters can now be maintained (they feed product names).
            new FieldDef("sizeUnitLetters", FieldType.Text, "الاختصار", "Letters") { Required = true, MaxLength = 5, InList = true },
            new FieldDef("sizeUnitLettersEn", FieldType.Text, "الاختصار بالإنجليزية", "Letters (EN)") { Required = true, MaxLength = 5 },
            new FieldDef("unitValue", FieldType.Integer, "قيمة الوحدة", "Unit value") { Required = true, InList = true })
        {
            Group = "catalog", SearchProperties = ["SizeUnitName", "SizeUnitNameEn"], Unique = Names("SizeUnitName", "SizeUnitNameEn"),
            LookupSelector = x => new LookupItem(x.SizeUnitId, x.SizeUnitName, x.SizeUnitNameEn),
            AfterSave = c => c.IsNew ? Task.CompletedTask
                : CatalogRules.RegenerateProductNamesAsync(c.Db, c.Db.Set<Product>().Where(p => p.Pack.SizeUnitId == c.Entity.SizeUnitId), c.Ct), // MD-151
        },

        // ---------------------------------------------------------------- customers (MD-180..187)
        new MasterEntity<Customer>("customers", "العملاء", "Customers", nameof(Customer.CustomerId),
            Ar("customerName"), En("customerNameEn"),
            new FieldDef("contactPerson", FieldType.Text, "مسئول الاتصال", "Contact person") { MaxLength = 255, InList = true },
            new FieldDef("contactEmail", FieldType.Email, "بريد مسئول الاتصال", "Contact e-mail") { Required = true, MaxLength = 255 }, // MD-180
            new FieldDef("contactTelNo", FieldType.Phone, "تليفون مسئول الاتصال", "Contact telephone") { MaxLength = 255 },
            new FieldDef("customerAddress", FieldType.Text, "العنوان", "Address") { MaxLength = 255 },
            new FieldDef("customerTelNo", FieldType.Phone, "التليفون", "Telephone") { MaxLength = 255 },
            new FieldDef("customerEmail", FieldType.Email, "البريد الإلكتروني", "E-mail") { MaxLength = 255 },
            new FieldDef("customerFax", FieldType.Phone, "الفاكس", "Fax") { MaxLength = 255 },
            Remarks())
        {
            Group = "people", AdminOnlyFlag = true,
            SearchProperties = ["CustomerName", "CustomerNameEn", "ContactPerson"], // MD-185; MD-181: no uniqueness check
            LookupSelector = x => new LookupItem(x.CustomerId, x.CustomerName, x.CustomerNameEn), LookupActiveOnly = false,
        },

        // ---------------------------------------------------------------- planning (PLN-001..011, PLN-080..085)
        new MasterEntity<Deal>("deals", "التعاقدات", "Deals", nameof(Deal.DealId),
            Ref("customerId", "العميل", "Customer", "customers", "Customer.CustomerName"),
            Ar("dealName"), En("dealNameEn"),
            new FieldDef("publishNotes", FieldType.Multiline, "ملاحظات النشر", "Notes") { MaxLength = 255 },
            Remarks())
        {
            Group = "planning",
            SearchProperties = ["DealName", "DealNameEn", "Customer.CustomerName"], // PLN-007
            // PLN-005/006 + D-01: one rule for insert and update — names unique per customer.
            Unique = Names("DealName", "DealNameEn", "CustomerId"),
            ParentProperty = "CustomerId", ParentField = "customerId", LookupActiveOnly = false,
            LookupSelector = x => new LookupItem(x.DealId, x.DealName, x.DealNameEn),
        },
        new MasterEntity<Schedule>("schedules", "الجداول الشهرية", "Monthly schedules", nameof(Schedule.ScheduleId),
            Ref("monthNo", "الشهر", "Month", "months", "MonthNoNavigation.MonthName") with { Filter = false },
            new FieldDef("year", FieldType.Integer, "السنة", "Year") { Required = true, InList = true, Pattern = "^(19|20)[0-9]{2}$" },
            Remarks())
        {
            Group = "planning",
            Unique = [new UniqueRule("monthNo", ["MonthNo", "Year"], "هذا الشهر مسجل من قبل", "This month already exists.")], // PLN-080
            LookupSelector = x => new LookupItem(x.ScheduleId,
                x.MonthNoNavigation.MonthName + " " + x.Year.ToString(), x.MonthNoNavigation.MonthNameEn + "-" + x.Year.ToString()), // PLN-085
            // PLN-081 / D-10: a new month cannot be in the past (validated on the server).
            BeforeSave = c =>
            {
                if (c.IsNew && c.Entity.Year * 12 + c.Entity.MonthNo < c.Clock.Now.Year * 12 + c.Clock.Now.Month)
                    throw new RequestValidationException(new Dictionary<string, string[]> { ["monthNo"] = ["لا يمكن إضافة شهر سابق", "A past month cannot be added."] });
                return Task.CompletedTask;
            },
        },

        // ---------------------------------------------------------------- read-only seed lookups
        new MasterEntity<Monthe>("months", "الشهور", "Months", nameof(Monthe.MonthNo),
            Ar("monthName"), En("monthNameEn"))
        { HasActive = false, CanCreate = false, CanEdit = false, CanDelete = false,
          LookupSelector = x => new LookupItem(x.MonthNo, x.MonthName, x.MonthNameEn) },
        new MasterEntity<OutletType>("outlet-types", "أنواع المنافذ", "Outlet types", nameof(OutletType.OutletTypeId),
            Ar("outletTypeName"), En("outletTypeNameEn"))
        { CanCreate = false, CanEdit = false, CanDelete = false, SearchProperties = ["OutletTypeName", "OutletTypeNameEn"],
          LookupSelector = x => new LookupItem(x.OutletTypeId, x.OutletTypeName, x.OutletTypeNameEn) },
        new MasterEntity<PackUse>("pack-uses", "استخدامات العبوات", "Pack uses", nameof(PackUse.PackUseId),
            Ar("packUseName"), En("packUseNameEn"))
        { CanCreate = false, CanEdit = false, CanDelete = false, LookupActiveOnly = false, // MD-153: seed data
          LookupSelector = x => new LookupItem(x.PackUseId, x.PackUseName, x.PackUseNameEn) },
    ];
}
