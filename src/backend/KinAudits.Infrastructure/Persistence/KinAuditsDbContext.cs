using System;
using System.Collections.Generic;
using Microsoft.EntityFrameworkCore;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;

namespace KinAudits.Infrastructure.Persistence;

public partial class KinAuditsDbContext : IdentityDbContext<ApplicationUser, ApplicationRole, string>
{
    public KinAuditsDbContext(DbContextOptions<KinAuditsDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<Brand> Brands { get; set; }

    public virtual DbSet<BrandsQuestion> BrandsQuestions { get; set; }

    public virtual DbSet<BrandsSurvey> BrandsSurveys { get; set; }

    public virtual DbSet<CalculationMethod> CalculationMethods { get; set; }

    public virtual DbSet<Campaign> Campaigns { get; set; }

    public virtual DbSet<CampaignsBrand> CampaignsBrands { get; set; }

    public virtual DbSet<CampaignsBrandsQuestion> CampaignsBrandsQuestions { get; set; }

    public virtual DbSet<CampaignsDistrict> CampaignsDistricts { get; set; }

    public virtual DbSet<CampaignsExportFormat> CampaignsExportFormats { get; set; }

    public virtual DbSet<CampaignsManufacturer> CampaignsManufacturers { get; set; }

    public virtual DbSet<CampaignsManufacturersQuestion> CampaignsManufacturersQuestions { get; set; }

    public virtual DbSet<CampaignsProduct> CampaignsProducts { get; set; }

    public virtual DbSet<CampaignsProductsQuestion> CampaignsProductsQuestions { get; set; }

    public virtual DbSet<CampaignsVisit> CampaignsVisits { get; set; }

    public virtual DbSet<CategoriesGrouping> CategoriesGroupings { get; set; }

    public virtual DbSet<Category> Categories { get; set; }

    public virtual DbSet<Chain> Chains { get; set; }

    public virtual DbSet<Choice> Choices { get; set; }

    public virtual DbSet<ChoiceList> ChoiceLists { get; set; }

    public virtual DbSet<City> Cities { get; set; }

    public virtual DbSet<Classification> Classifications { get; set; }

    public virtual DbSet<Customer> Customers { get; set; }

    public virtual DbSet<CustomerUser> CustomerUsers { get; set; }

    public virtual DbSet<Deal> Deals { get; set; }

    public virtual DbSet<DealsUser> DealsUsers { get; set; }

    public virtual DbSet<District> Districts { get; set; }

    public virtual DbSet<Employee> Employees { get; set; }

    public virtual DbSet<Execution> Executions { get; set; }

    public virtual DbSet<ExecutionReportsInstance> ExecutionReportsInstances { get; set; }

    public virtual DbSet<ExecutionReportsParameter> ExecutionReportsParameters { get; set; }

    public virtual DbSet<ExportFormat> ExportFormats { get; set; }

    public virtual DbSet<FailureReason> FailureReasons { get; set; }

    public virtual DbSet<Grouping> Groupings { get; set; }

    public virtual DbSet<GroupingType> GroupingTypes { get; set; }

    public virtual DbSet<Industry> Industries { get; set; }

    public virtual DbSet<IntervalType> IntervalTypes { get; set; }

    public virtual DbSet<Manufacturer> Manufacturers { get; set; }

    public virtual DbSet<ManufacturersQuestion> ManufacturersQuestions { get; set; }

    public virtual DbSet<ManufacturersSurvey> ManufacturersSurveys { get; set; }

    public virtual DbSet<Monthe> Monthes { get; set; }

    public virtual DbSet<Outlet> Outlets { get; set; }

    public virtual DbSet<OutletType> OutletTypes { get; set; }

    public virtual DbSet<OutletsGrouping> OutletsGroupings { get; set; }

    public virtual DbSet<Pack> Packs { get; set; }

    public virtual DbSet<PackSizeUnit> PackSizeUnits { get; set; }

    public virtual DbSet<PackType> PackTypes { get; set; }

    public virtual DbSet<PackUse> PackUses { get; set; }

    public virtual DbSet<PacksSegment> PacksSegments { get; set; }

    public virtual DbSet<Parameter> Parameters { get; set; }

    public virtual DbSet<ParametersTemplate> ParametersTemplates { get; set; }

    public virtual DbSet<Period> Periods { get; set; }

    public virtual DbSet<PresentationForm> PresentationForms { get; set; }

    public virtual DbSet<Product> Products { get; set; }

    public virtual DbSet<ProductsGrouping> ProductsGroupings { get; set; }

    public virtual DbSet<ProductsQuestion> ProductsQuestions { get; set; }

    public virtual DbSet<ProductsSurvey> ProductsSurveys { get; set; }

    public virtual DbSet<Question> Questions { get; set; }

    public virtual DbSet<QuestionAnswerFormat> QuestionAnswerFormats { get; set; }

    public virtual DbSet<QuestionType> QuestionTypes { get; set; }

    public virtual DbSet<Region> Regions { get; set; }

    public virtual DbSet<Report> Reports { get; set; }

    public virtual DbSet<ReportScope> ReportScopes { get; set; }

    public virtual DbSet<ReportSet> ReportSets { get; set; }

    public virtual DbSet<ReportTemplate> ReportTemplates { get; set; }

    public virtual DbSet<ReportTemplatesPresentation> ReportTemplatesPresentations { get; set; }

    public virtual DbSet<ReportType> ReportTypes { get; set; }

    public virtual DbSet<ReportsQuestion> ReportsQuestions { get; set; }

    public virtual DbSet<Schedule> Schedules { get; set; }

    public virtual DbSet<Segment> Segments { get; set; }

    public virtual DbSet<Setting> Settings { get; set; }

    public virtual DbSet<Status> Statuses { get; set; }

    public virtual DbSet<StatusType> StatusTypes { get; set; }

    public virtual DbSet<Survey> Surveys { get; set; }

    public virtual DbSet<SurveysQuestion> SurveysQuestions { get; set; }

    public virtual DbSet<SurveysReport> SurveysReports { get; set; }

    public virtual DbSet<TempOutlet> TempOutlets { get; set; }

    public virtual DbSet<Visit> Visits { get; set; }

    public virtual DbSet<VisitDetail> VisitDetails { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Brand>(entity =>
        {
            entity.HasKey(e => e.BrandId).HasName("PK_Table_1");

            entity.ToTable("brands");

            entity.Property(e => e.BrandId).HasColumnName("brandId");
            entity.Property(e => e.BrandName)
                .HasMaxLength(255)
                .HasColumnName("brandName");
            entity.Property(e => e.BrandNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("brandNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_brands_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.ManufacturerId).HasColumnName("manufacturerId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SegmentId).HasColumnName("segmentId");

            entity.HasOne(d => d.Manufacturer).WithMany(p => p.Brands)
                .HasForeignKey(d => d.ManufacturerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_brands_manufacturers");

            entity.HasOne(d => d.Segment).WithMany(p => p.Brands)
                .HasForeignKey(d => d.SegmentId)
                .HasConstraintName("FK_brands_segments");
        });

        modelBuilder.Entity<BrandsQuestion>(entity =>
        {
            entity.HasKey(e => e.SurveyQuestionId);

            entity.ToTable("brandsQuestions");

            entity.HasIndex(e => new { e.QuestionId, e.BrandId }, "UNQ_brandsQuestionnaires").IsUnique();

            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.BrandId).HasColumnName("brandId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_brandsQuestions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.QuestionId).HasColumnName("questionId");

            entity.HasOne(d => d.Brand).WithMany(p => p.BrandsQuestions)
                .HasForeignKey(d => d.BrandId)
                .HasConstraintName("FK_brandsQuestions_brands");

            entity.HasOne(d => d.Question).WithMany(p => p.BrandsQuestions)
                .HasForeignKey(d => d.QuestionId)
                .HasConstraintName("FK_brandsQuestions_questions");
        });

        modelBuilder.Entity<BrandsSurvey>(entity =>
        {
            entity.HasKey(e => e.SurveyAnswerId);

            entity.ToTable("brandsSurveys");

            entity.HasIndex(e => new { e.SurveyQuestionId, e.VisitId }, "UNQ_brandsSurveys").IsUnique();

            entity.Property(e => e.SurveyAnswerId).HasColumnName("surveyAnswerId");
            entity.Property(e => e.Answer)
                .HasMaxLength(255)
                .HasColumnName("answer");
            entity.Property(e => e.AnswerEn)
                .HasMaxLength(255)
                .HasColumnName("answerEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.VisitId).HasColumnName("visitId");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.BrandsSurveys)
                .HasForeignKey(d => d.SurveyQuestionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_brandsSurveys_brandsQuestions");

            entity.HasOne(d => d.Visit).WithMany(p => p.BrandsSurveys)
                .HasForeignKey(d => d.VisitId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_brandsSurveys_visits");
        });

        modelBuilder.Entity<CalculationMethod>(entity =>
        {
            entity.ToTable("calculationMethods");

            entity.Property(e => e.CalculationMethodId)
                .ValueGeneratedNever()
                .HasColumnName("calculationMethodId");
            entity.Property(e => e.CalculationMethodName)
                .HasMaxLength(255)
                .HasColumnName("calculationMethodName");
            entity.Property(e => e.CalculationMethodNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("calculationMethodNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_calculationMethods_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Campaign>(entity =>
        {
            entity.ToTable("campaigns");

            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.CampaignName)
                .HasMaxLength(255)
                .HasColumnName("campaignName");
            entity.Property(e => e.CampaignNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("campaignNameEN");
            entity.Property(e => e.DealId).HasColumnName("dealId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_campaigns_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsConfigured).HasColumnName("isConfigured");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_campaigns_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.PublishNotes).HasColumnName("publishNotes");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportScopeId)
                .HasDefaultValue(2L, "DF_campaigns_reportScopeId")
                .HasColumnName("reportScopeId");

            entity.HasOne(d => d.Deal).WithMany(p => p.Campaigns)
                .HasForeignKey(d => d.DealId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaigns_deals");

            entity.HasOne(d => d.ReportScope).WithMany(p => p.Campaigns)
                .HasForeignKey(d => d.ReportScopeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaigns_reportScopes");
        });

        modelBuilder.Entity<CampaignsBrand>(entity =>
        {
            entity.HasKey(e => e.CampaignBrandId);

            entity.ToTable("campaignsBrands");

            entity.HasIndex(e => new { e.BrandId, e.CampaignId }, "UNQ_campaignsBrands").IsUnique();

            entity.Property(e => e.CampaignBrandId).HasColumnName("campaignBrandId");
            entity.Property(e => e.BrandId).HasColumnName("brandId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");

            entity.HasOne(d => d.Brand).WithMany(p => p.CampaignsBrands)
                .HasForeignKey(d => d.BrandId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsBrands_brands");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsBrands)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsBrands_campaigns");
        });

        modelBuilder.Entity<CampaignsBrandsQuestion>(entity =>
        {
            entity.HasKey(e => new { e.CampaignBrandId, e.SurveyQuestionId, e.ReportSetId });

            entity.ToTable("campaignsBrandsQuestions");

            entity.Property(e => e.CampaignBrandId).HasColumnName("campaignBrandId");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.ReportSetId)
                .HasDefaultValue(1L, "DF_campaignsBrandsQuestions_reportSetId")
                .HasColumnName("reportSetId");

            entity.HasOne(d => d.CampaignBrand).WithMany(p => p.CampaignsBrandsQuestions)
                .HasForeignKey(d => d.CampaignBrandId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsBrandsQuestions_campaignsBrands");

            entity.HasOne(d => d.ReportSet).WithMany(p => p.CampaignsBrandsQuestions)
                .HasForeignKey(d => d.ReportSetId)
                .HasConstraintName("FK_campaignsBrandsQuestions_reportSets");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.CampaignsBrandsQuestions)
                .HasForeignKey(d => d.SurveyQuestionId)
                .HasConstraintName("FK_campaignsBrandsQuestions_brandsQuestions");
        });

        modelBuilder.Entity<CampaignsDistrict>(entity =>
        {
            entity.HasKey(e => e.CampaignDistrictId).HasName("PK_campaignsDistricts_1");

            entity.ToTable("campaignsDistricts");

            entity.HasIndex(e => new { e.CampaignId, e.DistrictId }, "UNQ_campaignsDistricts").IsUnique();

            entity.Property(e => e.CampaignDistrictId).HasColumnName("campaignDistrictId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.DistrictId).HasColumnName("districtId");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsDistricts)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsDistricts_campaigns");

            entity.HasOne(d => d.District).WithMany(p => p.CampaignsDistricts)
                .HasForeignKey(d => d.DistrictId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsDistricts_districts");
        });

        modelBuilder.Entity<CampaignsExportFormat>(entity =>
        {
            entity.HasKey(e => new { e.ExportFormatId, e.CampaignId });

            entity.ToTable("campaignsExportFormats");

            entity.Property(e => e.ExportFormatId).HasColumnName("exportFormatId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.IsPublished).HasColumnName("isPublished");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsExportFormats)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsExportFormats_campaigns");

            entity.HasOne(d => d.ExportFormat).WithMany(p => p.CampaignsExportFormats)
                .HasForeignKey(d => d.ExportFormatId)
                .HasConstraintName("FK_campaignsExportFormats_exportFormats");
        });

        modelBuilder.Entity<CampaignsManufacturer>(entity =>
        {
            entity.HasKey(e => e.CampaignManufacturerId).HasName("PK_campaignsManufacturers_1");

            entity.ToTable("campaignsManufacturers");

            entity.HasIndex(e => new { e.CampaignId, e.ManufacturerId }, "UNQ_campaignsManufacturers").IsUnique();

            entity.Property(e => e.CampaignManufacturerId).HasColumnName("campaignManufacturerId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.ManufacturerId).HasColumnName("manufacturerId");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsManufacturers)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsManufacturers_campaigns");

            entity.HasOne(d => d.Manufacturer).WithMany(p => p.CampaignsManufacturers)
                .HasForeignKey(d => d.ManufacturerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsManufacturers_manufacturers");
        });

        modelBuilder.Entity<CampaignsManufacturersQuestion>(entity =>
        {
            entity.HasKey(e => new { e.CampaignManufacturerId, e.SurveyQuestionId, e.ReportSetId });

            entity.ToTable("campaignsManufacturersQuestions");

            entity.Property(e => e.CampaignManufacturerId).HasColumnName("campaignManufacturerId");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.ReportSetId)
                .HasDefaultValue(1L, "DF_campaignsManufacturesQuestions_reportsCount")
                .HasColumnName("reportSetId");

            entity.HasOne(d => d.CampaignManufacturer).WithMany(p => p.CampaignsManufacturersQuestions)
                .HasForeignKey(d => d.CampaignManufacturerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsManufacturersQuestions_campaignsManufacturers");

            entity.HasOne(d => d.ReportSet).WithMany(p => p.CampaignsManufacturersQuestions)
                .HasForeignKey(d => d.ReportSetId)
                .HasConstraintName("FK_campaignsManufacturersQuestions_reportSets");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.CampaignsManufacturersQuestions)
                .HasForeignKey(d => d.SurveyQuestionId)
                .HasConstraintName("FK_campaignsManufacturersQuestions_manufacturersQuestions");
        });

        modelBuilder.Entity<CampaignsProduct>(entity =>
        {
            entity.HasKey(e => e.CampaignProductId).HasName("PK_campaignsProducts_1");

            entity.ToTable("campaignsProducts");

            entity.HasIndex(e => new { e.CampaignId, e.ProductId }, "UNQ_campaignsProducts").IsUnique();

            entity.Property(e => e.CampaignProductId).HasColumnName("campaignProductId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.ProductId).HasColumnName("productId");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsProducts)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsProducts_campaigns");

            entity.HasOne(d => d.Product).WithMany(p => p.CampaignsProducts)
                .HasForeignKey(d => d.ProductId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsProducts_products");
        });

        modelBuilder.Entity<CampaignsProductsQuestion>(entity =>
        {
            entity.HasKey(e => new { e.CampaignProductId, e.SurveyQuestionId, e.ReportSetId }).HasName("PK_campaignsProductsQuestions_1");

            entity.ToTable("campaignsProductsQuestions");

            entity.Property(e => e.CampaignProductId).HasColumnName("campaignProductId");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.ReportSetId)
                .HasDefaultValue(1L, "DF_campaignsProductsQuestions_reportSetId")
                .HasColumnName("reportSetId");

            entity.HasOne(d => d.CampaignProduct).WithMany(p => p.CampaignsProductsQuestions)
                .HasForeignKey(d => d.CampaignProductId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsProductsQuestions_campaignsProducts");

            entity.HasOne(d => d.ReportSet).WithMany(p => p.CampaignsProductsQuestions)
                .HasForeignKey(d => d.ReportSetId)
                .HasConstraintName("FK_campaignsProductsQuestions_reportSets");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.CampaignsProductsQuestions)
                .HasForeignKey(d => d.SurveyQuestionId)
                .HasConstraintName("FK_campaignsProductsQuestions_productsQuestions");
        });

        modelBuilder.Entity<CampaignsVisit>(entity =>
        {
            entity.HasKey(e => new { e.CampaignId, e.VisitId });

            entity.ToTable("campaignsVisits");

            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.VisitId).HasColumnName("visitId");
            entity.Property(e => e.CampaignDistrictId).HasColumnName("campaignDistrictId");
            entity.Property(e => e.CampaignVisitFreqNo)
                .HasDefaultValue(1L, "DF_campaignsVisits_campaignVisitFreqNo")
                .HasColumnName("campaignVisitFreqNo");

            entity.HasOne(d => d.CampaignDistrict).WithMany(p => p.CampaignsVisits)
                .HasForeignKey(d => d.CampaignDistrictId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_campaignsVisits_campaignsDistricts");

            entity.HasOne(d => d.Campaign).WithMany(p => p.CampaignsVisits)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_campaignsVisits_campaigns");

            entity.HasOne(d => d.Visit).WithMany(p => p.CampaignsVisits)
                .HasForeignKey(d => d.VisitId)
                .HasConstraintName("FK_campaignsVisits_visits");
        });

        modelBuilder.Entity<CategoriesGrouping>(entity =>
        {
            entity.HasKey(e => new { e.GroupingId, e.CategoryId });

            entity.ToTable("categoriesGroupings");

            entity.Property(e => e.GroupingId).HasColumnName("groupingId");
            entity.Property(e => e.CategoryId).HasColumnName("categoryId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_categoriesGroupings_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.TempName)
                .HasMaxLength(255)
                .HasColumnName("tempName");
            entity.Property(e => e.TempNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("tempNameEN");

            entity.HasOne(d => d.Category).WithMany(p => p.CategoriesGroupings)
                .HasForeignKey(d => d.CategoryId)
                .HasConstraintName("FK_categoriesGroupings_categories");

            entity.HasOne(d => d.Grouping).WithMany(p => p.CategoriesGroupings)
                .HasForeignKey(d => d.GroupingId)
                .HasConstraintName("FK_categoriesGroupings_groupings");
        });

        modelBuilder.Entity<Category>(entity =>
        {
            entity.ToTable("categories");

            entity.Property(e => e.CategoryId).HasColumnName("categoryId");
            entity.Property(e => e.CategoryName)
                .HasMaxLength(255)
                .HasColumnName("categoryName");
            entity.Property(e => e.CategoryNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("categoryNameEN");
            entity.Property(e => e.CategoryShortName)
                .HasMaxLength(50)
                .HasColumnName("categoryShortName");
            entity.Property(e => e.ClassificationId).HasColumnName("classificationId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_categories_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Classification).WithMany(p => p.Categories)
                .HasForeignKey(d => d.ClassificationId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_categories_classifications");
        });

        modelBuilder.Entity<Chain>(entity =>
        {
            entity.ToTable("chains");

            entity.Property(e => e.ChainId).HasColumnName("chainId");
            entity.Property(e => e.ChainName)
                .HasMaxLength(255)
                .HasColumnName("chainName");
            entity.Property(e => e.ChainNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("chainNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_chains_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Choice>(entity =>
        {
            entity.ToTable("choices");

            entity.Property(e => e.ChoiceId).HasColumnName("choiceId");
            entity.Property(e => e.ChoiceListId).HasColumnName("choiceListId");
            entity.Property(e => e.ChoiceOrder).HasColumnName("choiceOrder");
            entity.Property(e => e.ChoiceText)
                .HasMaxLength(255)
                .HasColumnName("choiceText");
            entity.Property(e => e.ChoiceTextEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("choiceTextEN");
            entity.Property(e => e.ChoiceValue)
                .HasMaxLength(255)
                .HasColumnName("choiceValue");

            entity.HasOne(d => d.ChoiceList).WithMany(p => p.Choices)
                .HasForeignKey(d => d.ChoiceListId)
                .HasConstraintName("FK_choices_choiceLists");
        });

        modelBuilder.Entity<ChoiceList>(entity =>
        {
            entity.ToTable("choiceLists");

            entity.Property(e => e.ChoiceListId).HasColumnName("choiceListId");
            entity.Property(e => e.ChoiceListName)
                .HasMaxLength(255)
                .HasColumnName("choiceListName");
            entity.Property(e => e.ChoiceListNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("choiceListNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_choiceLists_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsAppRecord).HasColumnName("isAppRecord");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<City>(entity =>
        {
            entity.ToTable("cities");

            entity.Property(e => e.CityId).HasColumnName("cityId");
            entity.Property(e => e.CityName)
                .HasMaxLength(50)
                .HasColumnName("cityName");
            entity.Property(e => e.CityNameEn)
                .HasMaxLength(50)
                .IsUnicode(false)
                .HasColumnName("cityNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_cities_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Classification>(entity =>
        {
            entity.ToTable("classifications");

            entity.Property(e => e.ClassificationId).HasColumnName("classificationId");
            entity.Property(e => e.ClassificationName)
                .HasMaxLength(255)
                .HasColumnName("classificationName");
            entity.Property(e => e.ClassificationNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("classificationNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_classifications_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsParentClassification)
                .HasDefaultValue(false, "DF_classifications_isParentClassification")
                .HasColumnName("isParentClassification");
            entity.Property(e => e.ParentClassificationId).HasColumnName("parentClassificationId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SegmentId).HasColumnName("segmentId");

            entity.HasOne(d => d.ParentClassification).WithMany(p => p.InverseParentClassification)
                .HasForeignKey(d => d.ParentClassificationId)
                .HasConstraintName("FK_classifications_ParentClassification");

            entity.HasOne(d => d.Segment).WithMany(p => p.Classifications)
                .HasForeignKey(d => d.SegmentId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_classifications_segments");
        });

        modelBuilder.Entity<Customer>(entity =>
        {
            entity.ToTable("customers");

            entity.Property(e => e.CustomerId).HasColumnName("customerId");
            entity.Property(e => e.ContactEmail)
                .HasMaxLength(255)
                .HasColumnName("contactEmail");
            entity.Property(e => e.ContactPerson)
                .HasMaxLength(255)
                .HasColumnName("contactPerson");
            entity.Property(e => e.ContactTelNo)
                .HasMaxLength(255)
                .HasColumnName("contactTelNo");
            entity.Property(e => e.CustomerAddress)
                .HasMaxLength(255)
                .HasColumnName("customerAddress");
            entity.Property(e => e.CustomerEmail)
                .HasMaxLength(255)
                .HasColumnName("customerEmail");
            entity.Property(e => e.CustomerFax)
                .HasMaxLength(255)
                .HasColumnName("customerFax");
            entity.Property(e => e.CustomerName)
                .HasMaxLength(255)
                .HasColumnName("customerName");
            entity.Property(e => e.CustomerNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("customerNameEN");
            entity.Property(e => e.CustomerTelNo)
                .HasMaxLength(255)
                .HasColumnName("customerTelNo");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_customers_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.LogoImgPath)
                .HasMaxLength(255)
                .HasColumnName("logoImgPath");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<CustomerUser>(entity =>
        {
            entity.ToTable("customerUsers");

            entity.Property(e => e.CustomerUserId).HasColumnName("customerUserId");
            entity.Property(e => e.CustomerId).HasColumnName("customerId");
            entity.Property(e => e.CustomerUserFullName)
                .HasMaxLength(255)
                .HasColumnName("customerUserFullName");
            entity.Property(e => e.Email)
                .HasMaxLength(255)
                .HasColumnName("email");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_customerUsers_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.JobTitle)
                .HasMaxLength(255)
                .HasColumnName("jobTitle");
            entity.Property(e => e.MobileNo1)
                .HasMaxLength(255)
                .HasColumnName("mobileNo1");
            entity.Property(e => e.MobileNo2)
                .HasMaxLength(255)
                .HasColumnName("mobileNo2");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.UserSecId)
                .HasMaxLength(128)
                .HasColumnName("userSecId");

            entity.HasOne(d => d.Customer).WithMany(p => p.CustomerUsers)
                .HasForeignKey(d => d.CustomerId)
                .HasConstraintName("FK_customerUsers_customers");
        });

        modelBuilder.Entity<Deal>(entity =>
        {
            entity.ToTable("deals");

            entity.Property(e => e.DealId).HasColumnName("dealId");
            entity.Property(e => e.AccessVisitLog).HasColumnName("accessVisitLog");
            entity.Property(e => e.AutoReporting)
                .HasDefaultValue(true, "DF_deals_autoReporting")
                .HasColumnName("autoReporting");
            entity.Property(e => e.CustomerId).HasColumnName("customerId");
            entity.Property(e => e.DealName)
                .HasMaxLength(255)
                .HasColumnName("dealName");
            entity.Property(e => e.DealNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("dealNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_deals_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_deals_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.MonitorProgress).HasColumnName("monitorProgress");
            entity.Property(e => e.PublishNotes).HasColumnName("publishNotes");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Customer).WithMany(p => p.Deals)
                .HasForeignKey(d => d.CustomerId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_deals_customers");
        });

        modelBuilder.Entity<DealsUser>(entity =>
        {
            entity.HasKey(e => new { e.DealId, e.UserSecId });

            entity.ToTable("dealsUsers");

            entity.Property(e => e.DealId).HasColumnName("dealId");
            entity.Property(e => e.UserSecId)
                .HasMaxLength(128)
                .HasColumnName("userSecId");

            entity.HasOne(d => d.Deal).WithMany(p => p.DealsUsers)
                .HasForeignKey(d => d.DealId)
                .HasConstraintName("FK_dealsUsers_deals");
        });

        modelBuilder.Entity<District>(entity =>
        {
            entity.ToTable("districts");

            entity.Property(e => e.DistrictId).HasColumnName("districtId");
            entity.Property(e => e.DistrictName)
                .HasMaxLength(255)
                .HasColumnName("districtName");
            entity.Property(e => e.DistrictNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("districtNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_districts_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.RegionId).HasColumnName("regionId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Region).WithMany(p => p.Districts)
                .HasForeignKey(d => d.RegionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_districts_regions");
        });

        modelBuilder.Entity<Employee>(entity =>
        {
            entity.ToTable("employees");

            entity.Property(e => e.EmployeeId).HasColumnName("employeeId");
            entity.Property(e => e.Address)
                .HasMaxLength(255)
                .HasColumnName("address");
            entity.Property(e => e.Company)
                .HasMaxLength(255)
                .HasColumnName("company");
            entity.Property(e => e.Email)
                .HasMaxLength(255)
                .HasColumnName("email");
            entity.Property(e => e.EmployeeName)
                .HasMaxLength(255)
                .HasColumnName("employeeName");
            entity.Property(e => e.HiringDate).HasColumnName("hiringDate");
            entity.Property(e => e.IdNo)
                .HasMaxLength(255)
                .HasColumnName("idNo");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_employees_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.JobTitle)
                .HasMaxLength(255)
                .HasColumnName("jobTitle");
            entity.Property(e => e.MobileNo1)
                .HasMaxLength(255)
                .HasColumnName("mobileNo1");
            entity.Property(e => e.MobileNo2)
                .HasMaxLength(255)
                .HasColumnName("mobileNo2");
            entity.Property(e => e.Qualification)
                .HasMaxLength(255)
                .HasColumnName("qualification");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SupervisorId).HasColumnName("supervisorId");
            entity.Property(e => e.UserSecId)
                .HasMaxLength(128)
                .HasColumnName("userSecId");

            entity.HasOne(d => d.Supervisor).WithMany(p => p.InverseSupervisor)
                .HasForeignKey(d => d.SupervisorId)
                .HasConstraintName("FK_employees_supervisor");
        });

        modelBuilder.Entity<Execution>(entity =>
        {
            entity.ToTable("executions");

            entity.Property(e => e.ExecutionId).HasColumnName("executionId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.ExecutionEndTime)
                .HasColumnType("datetime")
                .HasColumnName("executionEndTime");
            entity.Property(e => e.ExecutionName)
                .HasMaxLength(255)
                .HasColumnName("executionName");
            entity.Property(e => e.ExecutionNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("executionNameEN");
            entity.Property(e => e.ExecutionStartTime)
                .HasColumnType("datetime")
                .HasColumnName("executionStartTime");
            entity.Property(e => e.FromDate).HasColumnName("fromDate");
            entity.Property(e => e.FromPeriodId).HasColumnName("fromPeriodId");
            entity.Property(e => e.FromScheduleId).HasColumnName("fromScheduleId");
            entity.Property(e => e.HeaderNotes)
                .HasMaxLength(255)
                .HasColumnName("headerNotes");
            entity.Property(e => e.IntervalTypeId).HasColumnName("intervalTypeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_executions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsAutomatic).HasColumnName("isAutomatic");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_executions_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.PublishNotes).HasColumnName("publishNotes");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.StatusId)
                .HasDefaultValue(22L, "DF_executions_executionStatus")
                .HasColumnName("statusId");
            entity.Property(e => e.ToDate).HasColumnName("toDate");
            entity.Property(e => e.ToPeriodId).HasColumnName("toPeriodId");
            entity.Property(e => e.ToScheduleId).HasColumnName("toScheduleId");

            entity.HasOne(d => d.Campaign).WithMany(p => p.Executions)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_executions_campaigns");

            entity.HasOne(d => d.FromPeriod).WithMany(p => p.ExecutionFromPeriods)
                .HasForeignKey(d => d.FromPeriodId)
                .HasConstraintName("FK_executions_periodsFrom");

            entity.HasOne(d => d.FromSchedule).WithMany(p => p.ExecutionFromSchedules)
                .HasForeignKey(d => d.FromScheduleId)
                .HasConstraintName("FK_executions_schedulesFrom");

            entity.HasOne(d => d.IntervalType).WithMany(p => p.Executions)
                .HasForeignKey(d => d.IntervalTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_executions_intervalTypes");

            entity.HasOne(d => d.Status).WithMany(p => p.Executions)
                .HasForeignKey(d => d.StatusId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_executions_statuses");

            entity.HasOne(d => d.ToPeriod).WithMany(p => p.ExecutionToPeriods)
                .HasForeignKey(d => d.ToPeriodId)
                .HasConstraintName("FK_executions_periodsTo");

            entity.HasOne(d => d.ToSchedule).WithMany(p => p.ExecutionToSchedules)
                .HasForeignKey(d => d.ToScheduleId)
                .HasConstraintName("FK_executions_schedulesTo");
        });

        modelBuilder.Entity<ExecutionReportsInstance>(entity =>
        {
            entity.HasKey(e => e.ReportInstanceId).HasName("PK_executionReportsInstances_1");

            entity.ToTable("executionReportsInstances");

            entity.HasIndex(e => new { e.ReportSetId, e.ExecutionId, e.ExportFormatId, e.CityId, e.RegionId, e.DistrictId }, "UNQ_executionReportsInstances").IsUnique();

            entity.Property(e => e.ReportInstanceId).HasColumnName("reportInstanceId");
            entity.Property(e => e.CityId).HasColumnName("cityId");
            entity.Property(e => e.DistrictId).HasColumnName("districtId");
            entity.Property(e => e.ExecutionId).HasColumnName("executionId");
            entity.Property(e => e.ExportFormatId).HasColumnName("exportFormatId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_executionReportsInstances_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_executionReportsInstances_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.RegionId).HasColumnName("regionId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportInstanceName)
                .HasMaxLength(255)
                .HasColumnName("reportInstanceName");
            entity.Property(e => e.ReportInstanceNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reportInstanceNameEN");
            entity.Property(e => e.ReportInstancePath).HasColumnName("reportInstancePath");
            entity.Property(e => e.ReportOrder).HasColumnName("reportOrder");
            entity.Property(e => e.ReportSetId).HasColumnName("reportSetId");

            entity.HasOne(d => d.City).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.CityId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_executionReportsInstances_cities");

            entity.HasOne(d => d.District).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.DistrictId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_executionReportsInstances_districts");

            entity.HasOne(d => d.Execution).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.ExecutionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_executionReportsInstances_executions");

            entity.HasOne(d => d.ExportFormat).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.ExportFormatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_executionReportsInstances_exportFormats");

            entity.HasOne(d => d.Region).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.RegionId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_executionReportsInstances_regions");

            entity.HasOne(d => d.ReportSet).WithMany(p => p.ExecutionReportsInstances)
                .HasForeignKey(d => d.ReportSetId)
                .HasConstraintName("FK_executionReportsInstances_reportSets");
        });

        modelBuilder.Entity<ExecutionReportsParameter>(entity =>
        {
            entity.HasKey(e => new { e.ReportInstanceId, e.ParameterId });

            entity.ToTable("executionReportsParameters");

            entity.Property(e => e.ReportInstanceId).HasColumnName("reportInstanceId");
            entity.Property(e => e.ParameterId).HasColumnName("parameterId");
            entity.Property(e => e.ParameterValue).HasColumnName("parameterValue");

            entity.HasOne(d => d.Parameter).WithMany(p => p.ExecutionReportsParameters)
                .HasForeignKey(d => d.ParameterId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_executionReportsParameters_parameters");

            entity.HasOne(d => d.ReportInstance).WithMany(p => p.ExecutionReportsParameters)
                .HasForeignKey(d => d.ReportInstanceId)
                .HasConstraintName("FK_executionReportsParameters_executionReportsInstances");
        });

        modelBuilder.Entity<ExportFormat>(entity =>
        {
            entity.ToTable("exportFormats");

            entity.Property(e => e.ExportFormatId)
                .ValueGeneratedNever()
                .HasColumnName("exportFormatId");
            entity.Property(e => e.ExportFormatKey)
                .HasMaxLength(100)
                .IsUnicode(false)
                .HasColumnName("exportFormatKey");
            entity.Property(e => e.ExportFormatName)
                .HasMaxLength(255)
                .HasColumnName("exportFormatName");
            entity.Property(e => e.ExportFormatNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("exportFormatNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_exportFormats_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsReportFormat)
                .HasDefaultValue(true, "DF_exportFormats_isReportFormat")
                .HasColumnName("isReportFormat");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<FailureReason>(entity =>
        {
            entity.HasKey(e => e.ReasonCode);

            entity.ToTable("failureReasons");

            entity.Property(e => e.ReasonCode)
                .ValueGeneratedNever()
                .HasColumnName("reasonCode");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_failureReasons_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.ReasonText)
                .HasMaxLength(255)
                .HasColumnName("reasonText");
            entity.Property(e => e.ReasonTextEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reasonTextEN");
        });

        modelBuilder.Entity<Grouping>(entity =>
        {
            entity.ToTable("groupings");

            entity.Property(e => e.GroupingId).HasColumnName("groupingId");
            entity.Property(e => e.GroupingName)
                .HasMaxLength(255)
                .HasColumnName("groupingName");
            entity.Property(e => e.GroupingNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("groupingNameEN");
            entity.Property(e => e.GroupingTypeId).HasColumnName("groupingTypeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_groupings_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.GroupingType).WithMany(p => p.Groupings)
                .HasForeignKey(d => d.GroupingTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_groupings_groupingTypes");
        });

        modelBuilder.Entity<GroupingType>(entity =>
        {
            entity.ToTable("groupingTypes");

            entity.Property(e => e.GroupingTypeId)
                .ValueGeneratedNever()
                .HasColumnName("groupingTypeId");
            entity.Property(e => e.GroupingTypeName)
                .HasMaxLength(255)
                .HasColumnName("groupingTypeName");
            entity.Property(e => e.GroupingTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("groupingTypeNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_groupingTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Industry>(entity =>
        {
            entity.ToTable("industries");

            entity.Property(e => e.IndustryId).HasColumnName("industryId");
            entity.Property(e => e.IndustryName)
                .HasMaxLength(255)
                .HasColumnName("industryName");
            entity.Property(e => e.IndustryNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("industryNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_industries_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<IntervalType>(entity =>
        {
            entity.ToTable("intervalTypes");

            entity.Property(e => e.IntervalTypeId)
                .ValueGeneratedNever()
                .HasColumnName("intervalTypeId");
            entity.Property(e => e.IntervalTypeName)
                .HasMaxLength(255)
                .HasColumnName("intervalTypeName");
            entity.Property(e => e.IntervalTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("intervalTypeNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_intervalTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Manufacturer>(entity =>
        {
            entity.ToTable("manufacturers");

            entity.Property(e => e.ManufacturerId).HasColumnName("manufacturerId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_manufacturers_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsProvideCoolers).HasColumnName("isProvideCoolers");
            entity.Property(e => e.LogoImgPath)
                .HasMaxLength(255)
                .HasColumnName("logoImgPath");
            entity.Property(e => e.ManufacturerName)
                .HasMaxLength(255)
                .HasColumnName("manufacturerName");
            entity.Property(e => e.ManufacturerNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("manufacturerNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<ManufacturersQuestion>(entity =>
        {
            entity.HasKey(e => e.SurveyQuestionId);

            entity.ToTable("manufacturersQuestions");

            entity.HasIndex(e => new { e.QuestionId, e.ManufacturerId }, "UNQ_manufacturersQuestionnaires").IsUnique();

            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_manufacturersQuestions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.ManufacturerId).HasColumnName("manufacturerId");
            entity.Property(e => e.QuestionId).HasColumnName("questionId");

            entity.HasOne(d => d.Manufacturer).WithMany(p => p.ManufacturersQuestions)
                .HasForeignKey(d => d.ManufacturerId)
                .HasConstraintName("FK_manufacturersQuestions_manufacturers");

            entity.HasOne(d => d.Question).WithMany(p => p.ManufacturersQuestions)
                .HasForeignKey(d => d.QuestionId)
                .HasConstraintName("FK_manufacturersQuestions_questions");
        });

        modelBuilder.Entity<ManufacturersSurvey>(entity =>
        {
            entity.HasKey(e => e.SurveyAnswerId);

            entity.ToTable("manufacturersSurveys");

            entity.HasIndex(e => new { e.SurveyQuestionId, e.VisitId, e.CoolerEntityNo }, "UNQ_manufacturersSurveys").IsUnique();

            entity.Property(e => e.SurveyAnswerId).HasColumnName("surveyAnswerId");
            entity.Property(e => e.Answer)
                .HasMaxLength(255)
                .HasColumnName("answer");
            entity.Property(e => e.AnswerEn)
                .HasMaxLength(255)
                .HasColumnName("answerEN");
            entity.Property(e => e.CoolerEntityNo).HasColumnName("coolerEntityNo");
            entity.Property(e => e.IsCoolerAnswer).HasColumnName("isCoolerAnswer");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.VisitId).HasColumnName("visitId");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.ManufacturersSurveys)
                .HasForeignKey(d => d.SurveyQuestionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_manufacturersSurveys_manufacturersQuestions");

            entity.HasOne(d => d.Visit).WithMany(p => p.ManufacturersSurveys)
                .HasForeignKey(d => d.VisitId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_manufacturersSurveys_visits");
        });

        modelBuilder.Entity<Monthe>(entity =>
        {
            entity.HasKey(e => e.MonthNo);

            entity.ToTable("monthes");

            entity.Property(e => e.MonthNo)
                .ValueGeneratedNever()
                .HasColumnName("monthNo");
            entity.Property(e => e.MonthName)
                .HasMaxLength(20)
                .HasColumnName("monthName");
            entity.Property(e => e.MonthNameEn)
                .HasMaxLength(20)
                .IsUnicode(false)
                .HasColumnName("monthNameEN");
        });

        modelBuilder.Entity<Outlet>(entity =>
        {
            entity.ToTable("outlets");

            entity.Property(e => e.OutletId).HasColumnName("outletId");
            entity.Property(e => e.ChainId)
                .HasDefaultValue(-1L, "DF_outlets_chainId")
                .HasColumnName("chainId");
            entity.Property(e => e.ContactEmail)
                .HasMaxLength(255)
                .HasColumnName("contactEmail");
            entity.Property(e => e.ContactPerson)
                .HasMaxLength(255)
                .HasColumnName("contactPerson");
            entity.Property(e => e.ContactTelNo)
                .HasMaxLength(255)
                .HasColumnName("contactTelNo");
            entity.Property(e => e.CoordLat).HasColumnName("coord_Lat");
            entity.Property(e => e.CoordLong).HasColumnName("coord_Long");
            entity.Property(e => e.CreationDate)
                .HasDefaultValueSql("(getdate())", "DF_outlets_creationDate")
                .HasColumnType("datetime")
                .HasColumnName("creationDate");
            entity.Property(e => e.CreatorUserId)
                .HasMaxLength(128)
                .HasColumnName("creatorUserId");
            entity.Property(e => e.DistrictId).HasColumnName("districtId");
            entity.Property(e => e.Grade)
                .HasMaxLength(20)
                .HasColumnName("grade");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_outlets_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.OutletAddress)
                .HasMaxLength(255)
                .HasColumnName("outletAddress");
            entity.Property(e => e.OutletFax)
                .HasMaxLength(255)
                .HasColumnName("outletFax");
            entity.Property(e => e.OutletImagePath)
                .HasMaxLength(255)
                .HasColumnName("outletImagePath");
            entity.Property(e => e.OutletName)
                .HasMaxLength(255)
                .HasColumnName("outletName");
            entity.Property(e => e.OutletNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("outletNameEN");
            entity.Property(e => e.OutletTelNo)
                .HasMaxLength(255)
                .HasColumnName("outletTelNo");
            entity.Property(e => e.OutletTypeId).HasColumnName("outletTypeId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Chain).WithMany(p => p.Outlets)
                .HasForeignKey(d => d.ChainId)
                .HasConstraintName("FK_outlets_chains");

            entity.HasOne(d => d.District).WithMany(p => p.Outlets)
                .HasForeignKey(d => d.DistrictId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_outlets_districts");

            entity.HasOne(d => d.OutletType).WithMany(p => p.Outlets)
                .HasForeignKey(d => d.OutletTypeId)
                .HasConstraintName("FK_outlets_outletTypes");

            entity.HasMany(d => d.Segments).WithMany(p => p.Outlets)
                .UsingEntity<Dictionary<string, object>>(
                    "OutletsSegment",
                    r => r.HasOne<Segment>().WithMany()
                        .HasForeignKey("SegmentId")
                        .HasConstraintName("FK_outletsSegments_segments"),
                    l => l.HasOne<Outlet>().WithMany()
                        .HasForeignKey("OutletId")
                        .HasConstraintName("FK_outletsSegments_outlets"),
                    j =>
                    {
                        j.HasKey("OutletId", "SegmentId");
                        j.ToTable("outletsSegments");
                        j.IndexerProperty<long>("OutletId").HasColumnName("outletId");
                        j.IndexerProperty<long>("SegmentId").HasColumnName("segmentId");
                    });
        });

        modelBuilder.Entity<OutletType>(entity =>
        {
            entity.ToTable("outletTypes");

            entity.Property(e => e.OutletTypeId)
                .ValueGeneratedNever()
                .HasColumnName("outletTypeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_outletTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.OutletTypeName)
                .HasMaxLength(255)
                .HasColumnName("outletTypeName");
            entity.Property(e => e.OutletTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("outletTypeNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasMany(d => d.Segments).WithMany(p => p.OutletTypes)
                .UsingEntity<Dictionary<string, object>>(
                    "OutletTypesSegment",
                    r => r.HasOne<Segment>().WithMany()
                        .HasForeignKey("SegmentId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK_outletTypesSegments_segments"),
                    l => l.HasOne<OutletType>().WithMany()
                        .HasForeignKey("OutletTypeId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK_outletTypesSegments_outletTypes"),
                    j =>
                    {
                        j.HasKey("OutletTypeId", "SegmentId");
                        j.ToTable("outletTypesSegments");
                        j.IndexerProperty<long>("OutletTypeId").HasColumnName("outletTypeId");
                        j.IndexerProperty<long>("SegmentId").HasColumnName("segmentId");
                    });
        });

        modelBuilder.Entity<OutletsGrouping>(entity =>
        {
            entity.HasKey(e => new { e.GroupingId, e.OutletId }).HasName("PK_outletsGroupings_1");

            entity.ToTable("outletsGroupings");

            entity.Property(e => e.GroupingId).HasColumnName("groupingId");
            entity.Property(e => e.OutletId).HasColumnName("outletId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_outletsGroupings_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.TempName)
                .HasMaxLength(255)
                .HasColumnName("tempName");
            entity.Property(e => e.TempNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("tempNameEN");

            entity.HasOne(d => d.Grouping).WithMany(p => p.OutletsGroupings)
                .HasForeignKey(d => d.GroupingId)
                .HasConstraintName("FK_outletsGroupings_groupings");

            entity.HasOne(d => d.Outlet).WithMany(p => p.OutletsGroupings)
                .HasForeignKey(d => d.OutletId)
                .HasConstraintName("FK_outletsGroupings_outlets");
        });

        modelBuilder.Entity<Pack>(entity =>
        {
            entity.ToTable("packs");

            entity.HasIndex(e => new { e.PackSize, e.SizeUnitId, e.PackTypeId, e.PackUseId }, "UNQ_packs_properties").IsUnique();

            entity.Property(e => e.PackId).HasColumnName("packId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_packs_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.PackSize).HasColumnName("packSize");
            entity.Property(e => e.PackTypeId).HasColumnName("packTypeId");
            entity.Property(e => e.PackUseId).HasColumnName("packUseId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.RoundedSize).HasColumnName("roundedSize");
            entity.Property(e => e.SizeUnitId).HasColumnName("sizeUnitId");

            entity.HasOne(d => d.PackType).WithMany(p => p.Packs)
                .HasForeignKey(d => d.PackTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_packs_packTypes");

            entity.HasOne(d => d.PackUse).WithMany(p => p.Packs)
                .HasForeignKey(d => d.PackUseId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_packs_packUses");

            entity.HasOne(d => d.SizeUnit).WithMany(p => p.Packs)
                .HasForeignKey(d => d.SizeUnitId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_packs_packSizeUnits");
        });

        modelBuilder.Entity<PackSizeUnit>(entity =>
        {
            entity.HasKey(e => e.SizeUnitId);

            entity.ToTable("packSizeUnits");

            entity.Property(e => e.SizeUnitId).HasColumnName("sizeUnitId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_packSizeUnits_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.SizeUnitLetters)
                .HasMaxLength(5)
                .HasColumnName("sizeUnitLetters");
            entity.Property(e => e.SizeUnitLettersEn)
                .HasMaxLength(5)
                .IsUnicode(false)
                .HasColumnName("sizeUnitLettersEN");
            entity.Property(e => e.SizeUnitName)
                .HasMaxLength(255)
                .HasColumnName("sizeUnitName");
            entity.Property(e => e.SizeUnitNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("sizeUnitNameEN");
            entity.Property(e => e.UnitValue).HasColumnName("unitValue");
        });

        modelBuilder.Entity<PackType>(entity =>
        {
            entity.ToTable("packTypes");

            entity.Property(e => e.PackTypeId).HasColumnName("packTypeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_packTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.PackTypeName)
                .HasMaxLength(255)
                .HasColumnName("packTypeName");
            entity.Property(e => e.PackTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("packTypeNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<PackUse>(entity =>
        {
            entity.ToTable("packUses");

            entity.Property(e => e.PackUseId)
                .ValueGeneratedNever()
                .HasColumnName("packUseId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_packUses_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.PackUseName)
                .HasMaxLength(255)
                .HasColumnName("packUseName");
            entity.Property(e => e.PackUseNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("packUseNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<PacksSegment>(entity =>
        {
            entity.HasKey(e => new { e.SegmentId, e.PackId });

            entity.ToTable("packsSegments");

            entity.Property(e => e.SegmentId).HasColumnName("segmentId");
            entity.Property(e => e.PackId).HasColumnName("packId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_segmentsPacks_isActive")
                .HasColumnName("isActive");

            entity.HasOne(d => d.Pack).WithMany(p => p.PacksSegments)
                .HasForeignKey(d => d.PackId)
                .HasConstraintName("FK_packsSegments_packs");

            entity.HasOne(d => d.Segment).WithMany(p => p.PacksSegments)
                .HasForeignKey(d => d.SegmentId)
                .HasConstraintName("FK_packsSegments_segments");
        });

        modelBuilder.Entity<Parameter>(entity =>
        {
            entity.ToTable("parameters");

            entity.Property(e => e.ParameterId)
                .ValueGeneratedNever()
                .HasColumnName("parameterId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_parameters_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsLookupParameter).HasColumnName("isLookupParameter");
            entity.Property(e => e.ParameterKey)
                .HasMaxLength(255)
                .HasColumnName("parameterKey");
            entity.Property(e => e.ParameterName)
                .HasMaxLength(255)
                .HasColumnName("parameterName");
            entity.Property(e => e.ParameterNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("parameterNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<ParametersTemplate>(entity =>
        {
            entity.HasKey(e => new { e.ReportTemplateId, e.ParameterId });

            entity.ToTable("parametersTemplates");

            entity.Property(e => e.ReportTemplateId).HasColumnName("reportTemplateId");
            entity.Property(e => e.ParameterId).HasColumnName("parameterId");
            entity.Property(e => e.IsRequiredParameter).HasColumnName("isRequiredParameter");
            entity.Property(e => e.ReportParameterOrder).HasColumnName("reportParameterOrder");

            entity.HasOne(d => d.Parameter).WithMany(p => p.ParametersTemplates)
                .HasForeignKey(d => d.ParameterId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_parametersTemplates_parameters");

            entity.HasOne(d => d.ReportTemplate).WithMany(p => p.ParametersTemplates)
                .HasForeignKey(d => d.ReportTemplateId)
                .HasConstraintName("FK_parametersTemplates_reportTemplates");
        });

        modelBuilder.Entity<Period>(entity =>
        {
            entity.ToTable("periods");

            entity.Property(e => e.PeriodId).HasColumnName("periodId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.FromDate)
                .HasColumnType("datetime")
                .HasColumnName("fromDate");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_periods_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_periods_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.PeriodName)
                .HasMaxLength(255)
                .HasColumnName("periodName");
            entity.Property(e => e.PeriodNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("periodNameEN");
            entity.Property(e => e.PublishNotes).HasColumnName("publishNotes");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ToDate)
                .HasColumnType("datetime")
                .HasColumnName("toDate");

            entity.HasOne(d => d.Campaign).WithMany(p => p.Periods)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_periods_campaigns");
        });

        modelBuilder.Entity<PresentationForm>(entity =>
        {
            entity.ToTable("presentationForms");

            entity.Property(e => e.PresentationFormId)
                .ValueGeneratedNever()
                .HasColumnName("presentationFormId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_presentationForms_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsReportForm)
                .HasDefaultValue(true, "DF_Table1_isReportFormat")
                .HasColumnName("isReportForm");
            entity.Property(e => e.PresentationFormName)
                .HasMaxLength(255)
                .HasColumnName("presentationFormName");
            entity.Property(e => e.PresentationFormNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("presentationFormNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Product>(entity =>
        {
            entity.ToTable("products");

            entity.HasIndex(e => new { e.BrandId, e.PackId, e.CategoryId }, "UNQ_products_properties").IsUnique();

            entity.Property(e => e.ProductId).HasColumnName("productId");
            entity.Property(e => e.BrandId).HasColumnName("brandId");
            entity.Property(e => e.CategoryId).HasColumnName("categoryId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_products_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.PackId).HasColumnName("packId");
            entity.Property(e => e.ProductAlias)
                .HasMaxLength(255)
                .HasColumnName("productAlias");
            entity.Property(e => e.ProductName)
                .HasMaxLength(255)
                .HasColumnName("productName");
            entity.Property(e => e.ProductNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("productNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Brand).WithMany(p => p.Products)
                .HasForeignKey(d => d.BrandId)
                .HasConstraintName("FK_products_brands");

            entity.HasOne(d => d.Category).WithMany(p => p.Products)
                .HasForeignKey(d => d.CategoryId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_products_categories");

            entity.HasOne(d => d.Pack).WithMany(p => p.Products)
                .HasForeignKey(d => d.PackId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_products_packs");
        });

        modelBuilder.Entity<ProductsGrouping>(entity =>
        {
            entity.HasKey(e => new { e.GroupingId, e.ProductId });

            entity.ToTable("productsGroupings");

            entity.Property(e => e.GroupingId).HasColumnName("groupingId");
            entity.Property(e => e.ProductId).HasColumnName("productId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_productsGroupings_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.TempName)
                .HasMaxLength(255)
                .HasColumnName("tempName");
            entity.Property(e => e.TempNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("tempNameEN");

            entity.HasOne(d => d.Grouping).WithMany(p => p.ProductsGroupings)
                .HasForeignKey(d => d.GroupingId)
                .HasConstraintName("FK_productsGroupings_groupings");

            entity.HasOne(d => d.Product).WithMany(p => p.ProductsGroupings)
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK_productsGroupings_products");
        });

        modelBuilder.Entity<ProductsQuestion>(entity =>
        {
            entity.HasKey(e => e.SurveyQuestionId);

            entity.ToTable("productsQuestions");

            entity.HasIndex(e => new { e.ProductId, e.QuestionId }, "UNQ_productsQuestionnaires").IsUnique();

            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_productsQuestions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.ProductId).HasColumnName("productId");
            entity.Property(e => e.QuestionId).HasColumnName("questionId");

            entity.HasOne(d => d.Product).WithMany(p => p.ProductsQuestions)
                .HasForeignKey(d => d.ProductId)
                .HasConstraintName("FK_productsQuestions_products");

            entity.HasOne(d => d.Question).WithMany(p => p.ProductsQuestions)
                .HasForeignKey(d => d.QuestionId)
                .HasConstraintName("FK_productsQuestions_questions");
        });

        modelBuilder.Entity<ProductsSurvey>(entity =>
        {
            entity.HasKey(e => e.SurveyAnswerId);

            entity.ToTable("productsSurveys");

            entity.HasIndex(e => new { e.SurveyQuestionId, e.VisitId }, "UNQ_productsSurveys").IsUnique();

            entity.Property(e => e.SurveyAnswerId).HasColumnName("surveyAnswerId");
            entity.Property(e => e.Answer)
                .HasMaxLength(255)
                .HasColumnName("answer");
            entity.Property(e => e.AnswerEn)
                .HasMaxLength(255)
                .HasColumnName("answerEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SurveyQuestionId).HasColumnName("surveyQuestionId");
            entity.Property(e => e.VisitId).HasColumnName("visitId");

            entity.HasOne(d => d.SurveyQuestion).WithMany(p => p.ProductsSurveys)
                .HasForeignKey(d => d.SurveyQuestionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_productsSurveys_productsQuestions");

            entity.HasOne(d => d.Visit).WithMany(p => p.ProductsSurveys)
                .HasForeignKey(d => d.VisitId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_productsSurveys_visits");
        });

        modelBuilder.Entity<Question>(entity =>
        {
            entity.ToTable("questions");

            entity.Property(e => e.QuestionId).HasColumnName("questionId");
            entity.Property(e => e.AnswerFormatId).HasColumnName("answerFormatId");
            entity.Property(e => e.ChoiceListId).HasColumnName("choiceListId");
            entity.Property(e => e.DependQuestionId)
                .HasDefaultValue(0L, "DF_questions_dependQuestionId")
                .HasColumnName("dependQuestionId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_questions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsAppRecord)
                .HasDefaultValue(false, "DF_questions_isAppRecord")
                .HasColumnName("isAppRecord");
            entity.Property(e => e.IsVisitLog)
                .HasDefaultValue(true, "DF_questions_isVisitLog")
                .HasColumnName("isVisitLog");
            entity.Property(e => e.QuestionShortText)
                .HasMaxLength(50)
                .HasColumnName("questionShortText");
            entity.Property(e => e.QuestionText)
                .HasMaxLength(255)
                .HasColumnName("questionText");
            entity.Property(e => e.QuestionTextEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("questionTextEN");
            entity.Property(e => e.QuestionTypeId).HasColumnName("questionTypeId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.AnswerFormat).WithMany(p => p.Questions)
                .HasForeignKey(d => d.AnswerFormatId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_questions_questionAnswerFormats");

            entity.HasOne(d => d.ChoiceList).WithMany(p => p.Questions)
                .HasForeignKey(d => d.ChoiceListId)
                .HasConstraintName("FK_questions_choiceLists");

            entity.HasOne(d => d.DependQuestion).WithMany(p => p.InverseDependQuestion)
                .HasForeignKey(d => d.DependQuestionId)
                .HasConstraintName("FK_questions_dependQuestion");

            entity.HasOne(d => d.QuestionType).WithMany(p => p.Questions)
                .HasForeignKey(d => d.QuestionTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_questions_questionTypes");
        });

        modelBuilder.Entity<QuestionAnswerFormat>(entity =>
        {
            entity.HasKey(e => e.AnswerFormatId);

            entity.ToTable("questionAnswerFormats");

            entity.Property(e => e.AnswerFormatId)
                .ValueGeneratedNever()
                .HasColumnName("answerFormatId");
            entity.Property(e => e.AnswerFormatName)
                .HasMaxLength(255)
                .HasColumnName("answerFormatName");
            entity.Property(e => e.AnswerFormatNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("answerFormatNameEN");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_questionAnswerFormats_isActive_1")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<QuestionType>(entity =>
        {
            entity.ToTable("questionTypes");

            entity.Property(e => e.QuestionTypeId)
                .ValueGeneratedNever()
                .HasColumnName("questionTypeId");
            entity.Property(e => e.AnswerExpectedLength).HasColumnName("answerExpectedLength");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_questionTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.QuestionTypeName)
                .HasMaxLength(255)
                .HasColumnName("questionTypeName");
            entity.Property(e => e.QuestionTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("questionTypeNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
        });

        modelBuilder.Entity<Region>(entity =>
        {
            entity.ToTable("regions");

            entity.Property(e => e.RegionId).HasColumnName("regionId");
            entity.Property(e => e.CityId).HasColumnName("cityId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_regions_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.RegionName)
                .HasMaxLength(255)
                .HasColumnName("regionName");
            entity.Property(e => e.RegionNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("regionNameEN");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.City).WithMany(p => p.Regions)
                .HasForeignKey(d => d.CityId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_regions_cities");
        });

        modelBuilder.Entity<Report>(entity =>
        {
            entity.ToTable("reports");

            entity.Property(e => e.ReportId).HasColumnName("reportId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_reports_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsAppRecord).HasColumnName("isAppRecord");
            entity.Property(e => e.IsDefault).HasColumnName("isDefault");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportName)
                .HasMaxLength(255)
                .HasColumnName("reportName");
            entity.Property(e => e.ReportNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reportNameEN");
            entity.Property(e => e.ReportTypeId).HasColumnName("reportTypeId");

            entity.HasOne(d => d.ReportType).WithMany(p => p.Reports)
                .HasForeignKey(d => d.ReportTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_reports_reportTypes");
        });

        modelBuilder.Entity<ReportScope>(entity =>
        {
            entity.ToTable("reportScopes");

            entity.Property(e => e.ReportScopeId)
                .ValueGeneratedNever()
                .HasColumnName("reportScopeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_reportScopes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportScopeName)
                .HasMaxLength(255)
                .HasColumnName("reportScopeName");
            entity.Property(e => e.ReportScopeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reportScopeNameEN");
        });

        modelBuilder.Entity<ReportSet>(entity =>
        {
            entity.ToTable("reportSets");

            entity.Property(e => e.ReportSetId).HasColumnName("reportSetId");
            entity.Property(e => e.Answer)
                .HasMaxLength(255)
                .HasColumnName("answer");
            entity.Property(e => e.CalculationMethodId).HasColumnName("calculationMethodId");
            entity.Property(e => e.CampaignId).HasColumnName("campaignId");
            entity.Property(e => e.CategoryId).HasColumnName("categoryId");
            entity.Property(e => e.ChainId).HasColumnName("chainId");
            entity.Property(e => e.ClassificationId).HasColumnName("classificationId");
            entity.Property(e => e.GroupedBy).HasColumnName("groupedBy");
            entity.Property(e => e.HeaderGroupedBy).HasColumnName("headerGroupedBy");
            entity.Property(e => e.HeaderNotes)
                .HasMaxLength(255)
                .HasColumnName("headerNotes");
            entity.Property(e => e.IndustryId).HasColumnName("industryId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_reportSets_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsPublished)
                .HasDefaultValue(true, "DF_reportSets_isPublished")
                .HasColumnName("isPublished");
            entity.Property(e => e.OutletId).HasColumnName("outletId");
            entity.Property(e => e.OutletTypeId).HasColumnName("outletTypeId");
            entity.Property(e => e.PackUseId).HasColumnName("packUseId");
            entity.Property(e => e.PresentationFormId).HasColumnName("presentationFormId");
            entity.Property(e => e.PublishNotes).HasColumnName("publishNotes");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportSetName)
                .HasMaxLength(255)
                .HasColumnName("reportSetName");
            entity.Property(e => e.ReportSetNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reportSetNameEN");
            entity.Property(e => e.SegmentId).HasColumnName("segmentId");
            entity.Property(e => e.SurveyId).HasColumnName("surveyId");
            entity.Property(e => e.SurveyReportId).HasColumnName("surveyReportId");

            entity.HasOne(d => d.CalculationMethod).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.CalculationMethodId)
                .HasConstraintName("FK_reportSets_calculationMethods");

            entity.HasOne(d => d.Campaign).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.CampaignId)
                .HasConstraintName("FK_reportSets_campaigns");

            entity.HasOne(d => d.Category).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.CategoryId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_categories");

            entity.HasOne(d => d.Chain).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.ChainId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_chains");

            entity.HasOne(d => d.Classification).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.ClassificationId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_classifications");

            entity.HasOne(d => d.Industry).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.IndustryId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_industries");

            entity.HasOne(d => d.Outlet).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.OutletId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_outlets");

            entity.HasOne(d => d.OutletType).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.OutletTypeId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_outletTypes");

            entity.HasOne(d => d.PackUse).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.PackUseId)
                .HasConstraintName("FK_reportSets_packUses");

            entity.HasOne(d => d.PresentationForm).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.PresentationFormId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_presentationForms");

            entity.HasOne(d => d.Segment).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.SegmentId)
                .OnDelete(DeleteBehavior.SetNull)
                .HasConstraintName("FK_reportSets_segments");

            entity.HasOne(d => d.Survey).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.SurveyId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_reportSets_surveys");

            entity.HasOne(d => d.SurveyReport).WithMany(p => p.ReportSets)
                .HasForeignKey(d => d.SurveyReportId)
                .HasConstraintName("FK_reportSets_surveysReports");

            entity.HasMany(d => d.Executions).WithMany(p => p.ReportSets)
                .UsingEntity<Dictionary<string, object>>(
                    "ReportSetsExecution",
                    r => r.HasOne<Execution>().WithMany()
                        .HasForeignKey("ExecutionId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK_reportSetsExecutions_executions"),
                    l => l.HasOne<ReportSet>().WithMany()
                        .HasForeignKey("ReportSetId")
                        .HasConstraintName("FK_reportSetsExecutions_reportSets"),
                    j =>
                    {
                        j.HasKey("ReportSetId", "ExecutionId");
                        j.ToTable("reportSetsExecutions");
                        j.IndexerProperty<long>("ReportSetId").HasColumnName("reportSetId");
                        j.IndexerProperty<long>("ExecutionId").HasColumnName("executionId");
                    });
        });

        modelBuilder.Entity<ReportTemplate>(entity =>
        {
            entity.ToTable("reportTemplates");

            entity.Property(e => e.ReportTemplateId)
                .ValueGeneratedNever()
                .HasColumnName("reportTemplateId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_reportTemplates_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsDefault)
                .HasDefaultValue(true, "DF_reportTemplates_isDefault")
                .HasColumnName("isDefault");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportTemplateKey)
                .HasMaxLength(255)
                .HasColumnName("reportTemplateKey");
            entity.Property(e => e.ReportTypeId).HasColumnName("reportTypeId");
            entity.Property(e => e.SurveyId).HasColumnName("surveyId");

            entity.HasOne(d => d.ReportType).WithMany(p => p.ReportTemplates)
                .HasForeignKey(d => d.ReportTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_reportTemplates_reportTypes");

            entity.HasOne(d => d.Survey).WithMany(p => p.ReportTemplates)
                .HasForeignKey(d => d.SurveyId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_reportTemplates_surveys");
        });

        modelBuilder.Entity<ReportTemplatesPresentation>(entity =>
        {
            entity.HasKey(e => new { e.ReportTemplateId, e.PresentationFormId });

            entity.ToTable("reportTemplatesPresentations");

            entity.Property(e => e.ReportTemplateId).HasColumnName("reportTemplateId");
            entity.Property(e => e.PresentationFormId).HasColumnName("presentationFormId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.PresentationForm).WithMany(p => p.ReportTemplatesPresentations)
                .HasForeignKey(d => d.PresentationFormId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_reportTemplatesPresentations_presentationForms");

            entity.HasOne(d => d.ReportTemplate).WithMany(p => p.ReportTemplatesPresentations)
                .HasForeignKey(d => d.ReportTemplateId)
                .HasConstraintName("FK_reportTemplatesPresentations_reportTemplates");
        });

        modelBuilder.Entity<ReportType>(entity =>
        {
            entity.ToTable("reportTypes");

            entity.Property(e => e.ReportTypeId)
                .ValueGeneratedNever()
                .HasColumnName("reportTypeId");
            entity.Property(e => e.HasAnswerChoices)
                .HasDefaultValue(false, "DF_reportTypes_hasAnswerChoices")
                .HasColumnName("hasAnswerChoices");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_reportTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.IsAppVisible).HasColumnName("isAppVisible");
            entity.Property(e => e.MaxQuestions).HasColumnName("maxQuestions");
            entity.Property(e => e.MinQuestions)
                .HasDefaultValue(1L, "DF_reportTypes_maxQuestions1")
                .HasColumnName("minQuestions");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ReportTypeName)
                .HasMaxLength(255)
                .HasColumnName("reportTypeName");
            entity.Property(e => e.ReportTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("reportTypeNameEN");
        });

        modelBuilder.Entity<ReportsQuestion>(entity =>
        {
            entity.HasKey(e => new { e.ReportId, e.QuestionId });

            entity.ToTable("reportsQuestions");

            entity.Property(e => e.ReportId).HasColumnName("reportId");
            entity.Property(e => e.QuestionId).HasColumnName("questionId");
            entity.Property(e => e.IsRequiredQuestion)
                .HasDefaultValue(true, "DF_reportsQuestions_isRequired")
                .HasColumnName("isRequiredQuestion");
            entity.Property(e => e.QuestionOrder).HasColumnName("questionOrder");

            entity.HasOne(d => d.Question).WithMany(p => p.ReportsQuestions)
                .HasForeignKey(d => d.QuestionId)
                .HasConstraintName("FK_reportsQuestions_questions");

            entity.HasOne(d => d.Report).WithMany(p => p.ReportsQuestions)
                .HasForeignKey(d => d.ReportId)
                .HasConstraintName("FK_reportsQuestions_reports");
        });

        modelBuilder.Entity<Schedule>(entity =>
        {
            entity.ToTable("schedules");

            entity.HasIndex(e => new { e.MonthNo, e.Year }, "UNQ_schedules_months_years").IsUnique();

            entity.Property(e => e.ScheduleId).HasColumnName("scheduleId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_schedules_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.MonthNo).HasColumnName("monthNo");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.Year).HasColumnName("year");

            entity.HasOne(d => d.MonthNoNavigation).WithMany(p => p.Schedules)
                .HasForeignKey(d => d.MonthNo)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_schedules_monthes");
        });

        modelBuilder.Entity<Segment>(entity =>
        {
            entity.ToTable("segments");

            entity.Property(e => e.SegmentId).HasColumnName("segmentId");
            entity.Property(e => e.IndustryId).HasColumnName("industryId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_segments_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SegmentName)
                .HasMaxLength(255)
                .HasColumnName("segmentName");
            entity.Property(e => e.SegmentNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("segmentNameEN");
            entity.Property(e => e.StoredInCoolers).HasColumnName("storedInCoolers");

            entity.HasOne(d => d.Industry).WithMany(p => p.Segments)
                .HasForeignKey(d => d.IndustryId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_segments_industries");
        });

        modelBuilder.Entity<Setting>(entity =>
        {
            entity.ToTable("settings");

            entity.Property(e => e.SettingId).HasColumnName("settingId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_settings_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SettingKey)
                .HasMaxLength(255)
                .HasColumnName("settingKey");
            entity.Property(e => e.SettingName)
                .HasMaxLength(255)
                .HasColumnName("settingName");
            entity.Property(e => e.SettingNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("settingNameEN");
            entity.Property(e => e.SettingValue)
                .HasMaxLength(255)
                .HasColumnName("settingValue");
        });

        modelBuilder.Entity<Status>(entity =>
        {
            entity.ToTable("statuses");

            entity.Property(e => e.StatusId)
                .ValueGeneratedNever()
                .HasColumnName("statusId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_statuses_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.StatusName)
                .HasMaxLength(255)
                .HasColumnName("statusName");
            entity.Property(e => e.StatusNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("statusNameEN");
            entity.Property(e => e.StatusTypeId).HasColumnName("statusTypeId");

            entity.HasOne(d => d.StatusType).WithMany(p => p.Statuses)
                .HasForeignKey(d => d.StatusTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_statuses_statusTypes");
        });

        modelBuilder.Entity<StatusType>(entity =>
        {
            entity.ToTable("statusTypes");

            entity.Property(e => e.StatusTypeId)
                .ValueGeneratedNever()
                .HasColumnName("statusTypeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_statusTypes_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.StatusTypeName)
                .HasMaxLength(255)
                .HasColumnName("statusTypeName");
            entity.Property(e => e.StatusTypeNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("statusTypeNameEN");
        });

        modelBuilder.Entity<Survey>(entity =>
        {
            entity.ToTable("surveys");

            entity.Property(e => e.SurveyId)
                .ValueGeneratedNever()
                .HasColumnName("surveyId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_surveys_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.SurveyKey)
                .HasMaxLength(50)
                .HasColumnName("surveyKey");
            entity.Property(e => e.SurveyName)
                .HasMaxLength(255)
                .HasColumnName("surveyName");
            entity.Property(e => e.SurveyNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("surveyNameEN");
        });

        modelBuilder.Entity<SurveysQuestion>(entity =>
        {
            entity.HasKey(e => new { e.SurveyId, e.QuestionId });

            entity.ToTable("surveysQuestions");

            entity.Property(e => e.SurveyId).HasColumnName("surveyId");
            entity.Property(e => e.QuestionId).HasColumnName("questionId");
            entity.Property(e => e.IsCoolerQuestion).HasColumnName("isCoolerQuestion");
            entity.Property(e => e.QuestionOrder).HasColumnName("questionOrder");

            entity.HasOne(d => d.Question).WithMany(p => p.SurveysQuestions)
                .HasForeignKey(d => d.QuestionId)
                .HasConstraintName("FK_surveysQuestions_questions");

            entity.HasOne(d => d.Survey).WithMany(p => p.SurveysQuestions)
                .HasForeignKey(d => d.SurveyId)
                .HasConstraintName("FK_surveysQuestions_surveys");
        });

        modelBuilder.Entity<SurveysReport>(entity =>
        {
            entity.HasKey(e => e.SurveyReportId).HasName("PK_SurveyReports");

            entity.ToTable("surveysReports");

            entity.HasIndex(e => new { e.ReportId, e.SurveyId }, "UNQ_surveysReports").IsUnique();

            entity.Property(e => e.SurveyReportId).HasColumnName("surveyReportId");
            entity.Property(e => e.IsCoolerReport)
                .HasDefaultValue(false, "DF_surveysReports_isCoolerQuestion")
                .HasColumnName("isCoolerReport");
            entity.Property(e => e.ReportId).HasColumnName("reportId");
            entity.Property(e => e.SurveyId).HasColumnName("surveyId");

            entity.HasOne(d => d.Report).WithMany(p => p.SurveysReports)
                .HasForeignKey(d => d.ReportId)
                .HasConstraintName("FK_surveysReports_reports");

            entity.HasOne(d => d.Survey).WithMany(p => p.SurveysReports)
                .HasForeignKey(d => d.SurveyId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_surveysReports_surveys");

            entity.HasMany(d => d.ReportTemplates).WithMany(p => p.SurveyReports)
                .UsingEntity<Dictionary<string, object>>(
                    "SurveysReportsTemplate",
                    r => r.HasOne<ReportTemplate>().WithMany()
                        .HasForeignKey("ReportTemplateId")
                        .HasConstraintName("FK_surveysReportsTemplates_reportTemplates"),
                    l => l.HasOne<SurveysReport>().WithMany()
                        .HasForeignKey("SurveyReportId")
                        .HasConstraintName("FK_surveysReportsTemplates_surveysReports"),
                    j =>
                    {
                        j.HasKey("SurveyReportId", "ReportTemplateId");
                        j.ToTable("surveysReportsTemplates");
                        j.IndexerProperty<long>("SurveyReportId").HasColumnName("surveyReportId");
                        j.IndexerProperty<long>("ReportTemplateId").HasColumnName("reportTemplateId");
                    });
        });

        modelBuilder.Entity<TempOutlet>(entity =>
        {
            entity.ToTable("tempOutlets");

            entity.Property(e => e.TempOutletId).HasColumnName("tempOutletId");
            entity.Property(e => e.ChainId).HasColumnName("chainId");
            entity.Property(e => e.ContactEmail)
                .HasMaxLength(255)
                .HasColumnName("contactEmail");
            entity.Property(e => e.ContactPerson)
                .HasMaxLength(255)
                .HasColumnName("contactPerson");
            entity.Property(e => e.ContactTelNo)
                .HasMaxLength(255)
                .HasColumnName("contactTelNo");
            entity.Property(e => e.CoordX).HasColumnName("coord_X");
            entity.Property(e => e.CoordY).HasColumnName("coord_Y");
            entity.Property(e => e.CreatorUserId)
                .HasMaxLength(128)
                .HasColumnName("creatorUserId");
            entity.Property(e => e.DistrictId).HasColumnName("districtId");
            entity.Property(e => e.Grade)
                .HasMaxLength(20)
                .HasColumnName("grade");
            entity.Property(e => e.OtherDistrictName)
                .HasMaxLength(255)
                .HasColumnName("otherDistrictName");
            entity.Property(e => e.OutletAddress)
                .HasMaxLength(255)
                .HasColumnName("outletAddress");
            entity.Property(e => e.OutletFax)
                .HasMaxLength(255)
                .HasColumnName("outletFax");
            entity.Property(e => e.OutletImagePath)
                .HasMaxLength(255)
                .HasColumnName("outletImagePath");
            entity.Property(e => e.OutletName)
                .HasMaxLength(255)
                .HasColumnName("outletName");
            entity.Property(e => e.OutletNameEn)
                .HasMaxLength(255)
                .IsUnicode(false)
                .HasColumnName("outletNameEN");
            entity.Property(e => e.OutletTelNo)
                .HasMaxLength(255)
                .HasColumnName("outletTelNo");
            entity.Property(e => e.OutletTypeId).HasColumnName("outletTypeId");
            entity.Property(e => e.RegionId).HasColumnName("regionId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");

            entity.HasOne(d => d.Chain).WithMany(p => p.TempOutlets)
                .HasForeignKey(d => d.ChainId)
                .HasConstraintName("FK_tempOutlets_chains");

            entity.HasOne(d => d.District).WithMany(p => p.TempOutlets)
                .HasForeignKey(d => d.DistrictId)
                .HasConstraintName("FK_tempOutlets_districts");

            entity.HasOne(d => d.OutletType).WithMany(p => p.TempOutlets)
                .HasForeignKey(d => d.OutletTypeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_tempOutlets_outletTypes");

            entity.HasOne(d => d.Region).WithMany(p => p.TempOutlets)
                .HasForeignKey(d => d.RegionId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_tempOutlets_regions");

            entity.HasMany(d => d.Segments).WithMany(p => p.TempOutlets)
                .UsingEntity<Dictionary<string, object>>(
                    "TempOutletsSegment",
                    r => r.HasOne<Segment>().WithMany()
                        .HasForeignKey("SegmentId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK_tempOutletsSegments_segments"),
                    l => l.HasOne<TempOutlet>().WithMany()
                        .HasForeignKey("TempOutletId")
                        .OnDelete(DeleteBehavior.ClientSetNull)
                        .HasConstraintName("FK_tempOutletsSegments_tempOutlets"),
                    j =>
                    {
                        j.HasKey("TempOutletId", "SegmentId");
                        j.ToTable("tempOutletsSegments");
                        j.IndexerProperty<long>("TempOutletId").HasColumnName("tempOutletId");
                        j.IndexerProperty<long>("SegmentId").HasColumnName("segmentId");
                    });
        });

        modelBuilder.Entity<Visit>(entity =>
        {
            entity.HasKey(e => e.VisitId).HasName("PK_visits_1");

            entity.ToTable("visits");

            entity.Property(e => e.VisitId).HasColumnName("visitId");
            entity.Property(e => e.AssignedDate)
                .HasColumnType("datetime")
                .HasColumnName("assignedDate");
            entity.Property(e => e.DeadlineDate)
                .HasColumnType("datetime")
                .HasColumnName("deadlineDate");
            entity.Property(e => e.EmployeeId).HasColumnName("employeeId");
            entity.Property(e => e.IsActive)
                .HasDefaultValue(true, "DF_visits_isActive")
                .HasColumnName("isActive");
            entity.Property(e => e.OutletId).HasColumnName("outletId");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.ScheduleId).HasColumnName("scheduleId");
            entity.Property(e => e.VisitFreqNo)
                .HasDefaultValue(1L, "DF_visits_visitFreqNo")
                .HasColumnName("visitFreqNo");

            entity.HasOne(d => d.Employee).WithMany(p => p.Visits)
                .HasForeignKey(d => d.EmployeeId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_visits_employees");

            entity.HasOne(d => d.Outlet).WithMany(p => p.Visits)
                .HasForeignKey(d => d.OutletId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_visits_outlets");

            entity.HasOne(d => d.Schedule).WithMany(p => p.Visits)
                .HasForeignKey(d => d.ScheduleId)
                .OnDelete(DeleteBehavior.ClientSetNull)
                .HasConstraintName("FK_visits_schedules");
        });

        modelBuilder.Entity<VisitDetail>(entity =>
        {
            entity.HasKey(e => e.VisitId);

            entity.ToTable("visitDetails");

            entity.Property(e => e.VisitId)
                .ValueGeneratedNever()
                .HasColumnName("visitId");
            entity.Property(e => e.EligibleFrom).HasColumnName("eligibleFrom");
            entity.Property(e => e.EndLatitude).HasColumnName("endLatitude");
            entity.Property(e => e.EndLongitude).HasColumnName("endLongitude");
            entity.Property(e => e.EndTime)
                .HasColumnType("datetime")
                .HasColumnName("endTime");
            entity.Property(e => e.FailureReasonCode).HasColumnName("failureReasonCode");
            entity.Property(e => e.Remarks)
                .HasMaxLength(255)
                .HasColumnName("remarks");
            entity.Property(e => e.StartLatitude).HasColumnName("startLatitude");
            entity.Property(e => e.StartLongitude).HasColumnName("startLongitude");
            entity.Property(e => e.StartTime)
                .HasColumnType("datetime")
                .HasColumnName("startTime");
            entity.Property(e => e.StatusId)
                .HasDefaultValue(1L, "DF_visitDetails_statusId")
                .HasColumnName("statusId");
            entity.Property(e => e.SurveyorComments)
                .HasMaxLength(255)
                .HasColumnName("surveyorComments");
            entity.Property(e => e.VisitPicPath)
                .HasMaxLength(255)
                .HasColumnName("visitPicPath");

            entity.HasOne(d => d.FailureReasonCodeNavigation).WithMany(p => p.VisitDetails)
                .HasForeignKey(d => d.FailureReasonCode)
                .HasConstraintName("FK_visitDetails_failureReasons");

            entity.HasOne(d => d.Status).WithMany(p => p.VisitDetails)
                .HasForeignKey(d => d.StatusId)
                .HasConstraintName("FK_visitDetails_statuses");

            entity.HasOne(d => d.Visit).WithOne(p => p.VisitDetail)
                .HasForeignKey<VisitDetail>(d => d.VisitId)
                .HasConstraintName("FK_visitDetails_visits");
        });

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}
