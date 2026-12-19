using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage.ValueConversion;
using KinAudits.Domain.Entities;
using KinAudits.Domain.Identity;

namespace KinAudits.Infrastructure.Persistence;

/// <summary>
/// Hand-written half of the scaffolded context: maps ASP.NET Core Identity onto the
/// legacy Identity 2.x tables (see database/migrations/001_identity_core_compat.sql)
/// and maps the tables added by the new system.
/// </summary>
public partial class KinAuditsDbContext : KinAudits.Application.Common.IAppDbContext
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<SurveySubmission> SurveySubmissions => Set<SurveySubmission>();

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder)
    {
        // Identity defaults first, then override them to fit the legacy schema.
        base.OnModelCreating(modelBuilder);

        // outlets.chainId has DB default −1 (sentinel chain). The legacy Add page stores NULL for "no chain"
        // (MD-160), so EF must always send the value instead of falling back to the default.
        modelBuilder.Entity<Domain.Entities.Outlet>().Property(e => e.ChainId).ValueGeneratedNever();

        // Same trap for other columns with a DB default: EF omits a value equal to the CLR default (null / false / 0)
        // and the database default wins. These are written explicitly by the legacy SPs and by our code:
        // - questions.dependQuestionId defaults to 0, which breaks FK_questions_dependQuestion; NULL means "no dependency".
        // - questions.isVisitLog defaults to 1; new questions are not visit-log questions (MD-254).
        // - campaigns/reportSets.isPublished default to 1; new campaigns and report sets start unpublished (PLN-023).
        // Columns a screen never writes (e.g. deals.autoReporting / isPublished, PLN-011) keep their DB default on purpose.
        modelBuilder.Entity<Domain.Entities.Question>().Property(e => e.DependQuestionId).ValueGeneratedNever();
        modelBuilder.Entity<Domain.Entities.Question>().Property(e => e.IsVisitLog).ValueGeneratedNever();
        modelBuilder.Entity<Domain.Entities.Question>().Property(e => e.IsAppRecord).ValueGeneratedNever();
        modelBuilder.Entity<Domain.Entities.Campaign>().Property(e => e.IsPublished).ValueGeneratedNever();
        modelBuilder.Entity<Domain.Entities.ReportSet>().Property(e => e.IsPublished).ValueGeneratedNever();

        // Legacy column LockoutEndDateUtc (datetime, UTC) <-> Core LockoutEnd (DateTimeOffset?).
        var lockoutConverter = new ValueConverter<DateTimeOffset?, DateTime?>(
            v => v.HasValue ? v.Value.UtcDateTime : null,
            v => v.HasValue ? new DateTimeOffset(DateTime.SpecifyKind(v.Value, DateTimeKind.Utc)) : null);

        modelBuilder.Entity<ApplicationUser>(b =>
        {
            b.ToTable("AspNetUsers");
            b.Property(u => u.Id).HasMaxLength(128);
            b.Property(u => u.LockoutEnd).HasColumnName("LockoutEndDateUtc").HasColumnType("datetime").HasConversion(lockoutConverter);
            // Persisted computed columns: always UPPER(UserName)/UPPER(Email); never written by EF.
            b.Property(u => u.NormalizedUserName).HasComputedColumnSql("CAST(UPPER([UserName]) AS NVARCHAR(256))", stored: true);
            b.Property(u => u.NormalizedEmail).HasComputedColumnSql("CAST(UPPER([Email]) AS NVARCHAR(256))", stored: true);
        });

        modelBuilder.Entity<ApplicationRole>(b =>
        {
            b.ToTable("AspNetRoles");
            b.Property(r => r.Id).HasMaxLength(128);
            b.Property(r => r.DisplayName).HasColumnName("displayName").HasMaxLength(256);
            b.Property(r => r.IsActive).HasColumnName("isActive").HasDefaultValue(true);
            b.Property(r => r.NormalizedName).HasComputedColumnSql("CAST(UPPER([Name]) AS NVARCHAR(256))", stored: true);
        });

        modelBuilder.Entity<IdentityUserLogin<string>>(b =>
        {
            b.ToTable("AspNetUserLogins");
            b.HasKey(l => new { l.LoginProvider, l.ProviderKey, l.UserId }); // legacy 3-part key
        });
        modelBuilder.Entity<IdentityUserRole<string>>().ToTable("AspNetUserRoles");
        modelBuilder.Entity<IdentityUserClaim<string>>().ToTable("AspNetUserClaims");
        modelBuilder.Entity<IdentityRoleClaim<string>>().ToTable("AspNetRoleClaims");
        modelBuilder.Entity<IdentityUserToken<string>>().ToTable("AspNetUserTokens");

        modelBuilder.Entity<RefreshToken>(b =>
        {
            b.ToTable("refreshTokens");
            b.HasKey(t => t.RefreshTokenId);
            b.Property(t => t.RefreshTokenId).HasColumnName("refreshTokenId");
            b.Property(t => t.UserSecId).HasColumnName("userSecId").HasMaxLength(128);
            b.Property(t => t.TokenHash).HasColumnName("tokenHash").HasMaxLength(128);
            b.Property(t => t.ClientType).HasColumnName("clientType").HasMaxLength(20);
            b.Property(t => t.CreatedAtUtc).HasColumnName("createdAtUtc");
            b.Property(t => t.ExpiresAtUtc).HasColumnName("expiresAtUtc");
            b.Property(t => t.RevokedAtUtc).HasColumnName("revokedAtUtc");
            b.Property(t => t.ReplacedByHash).HasColumnName("replacedByHash").HasMaxLength(128);
            b.HasIndex(t => t.TokenHash).IsUnique();
        });

        modelBuilder.Entity<SurveySubmission>(b =>
        {
            b.ToTable("surveySubmissions");
            b.HasKey(s => s.SubmissionId);
            b.Property(s => s.SubmissionId).HasColumnName("submissionId").ValueGeneratedNever();
            b.Property(s => s.VisitId).HasColumnName("visitId");
            b.Property(s => s.EmployeeId).HasColumnName("employeeId");
            b.Property(s => s.ReceivedAtUtc).HasColumnName("receivedAtUtc");
            b.Property(s => s.ResultStatus).HasColumnName("resultStatus").HasMaxLength(20);
        });
    }
}
