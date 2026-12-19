namespace KinAudits.Domain.Entities;

// NOTE: files under Entities/Added are hand-written for tables introduced by
// database/migrations/*.sql. Everything else under Entities/ is scaffolded from the
// legacy schema (see docs/architecture.md, "Re-scaffolding").

/// <summary>Rotating refresh token (stored as SHA-256 hash only). Table: refreshTokens.</summary>
public class RefreshToken
{
    public long RefreshTokenId { get; set; }
    public string UserSecId { get; set; } = null!;
    public string TokenHash { get; set; } = null!;
    public string ClientType { get; set; } = null!;
    public DateTime CreatedAtUtc { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public DateTime? RevokedAtUtc { get; set; }
    public string? ReplacedByHash { get; set; }

    public bool IsActive(DateTime nowUtc) => RevokedAtUtc is null && ExpiresAtUtc > nowUtc;
}

/// <summary>Idempotency record for mobile survey submissions. Table: surveySubmissions.</summary>
public class SurveySubmission
{
    public Guid SubmissionId { get; set; }
    public long VisitId { get; set; }
    public long EmployeeId { get; set; }
    public DateTime ReceivedAtUtc { get; set; }
    public string ResultStatus { get; set; } = null!;
}
