/*
  001 - ASP.NET Core Identity compatibility (ADDITIVE ONLY)
  ---------------------------------------------------------
  Makes the legacy ASP.NET Identity 2.x tables usable by ASP.NET Core Identity
  WITHOUT changing or dropping any existing column, so the legacy Web Forms apps
  can keep running against the same database during the parallel-run period.

  - Normalized* columns are PERSISTED COMPUTED columns (UPPER of the source column).
    Users/roles created by the legacy app are therefore immediately visible to the
    new app, and EF Core never writes these columns.
  - LockoutEnd is NOT added: the new app maps LockoutEnd onto the legacy
    LockoutEndDateUtc column through a value converter.
  - Password hashes are untouched. The new app verifies Identity v2 hashes and
    (while PasswordHashCompatibility = V2 in appsettings) keeps writing v2 hashes,
    so a password changed in the new app still works in the legacy app.

  Idempotent: safe to run more than once.
*/
SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------- AspNetUsers ---------- */
IF COL_LENGTH('dbo.AspNetUsers', 'NormalizedUserName') IS NULL
    ALTER TABLE dbo.AspNetUsers ADD NormalizedUserName AS CAST(UPPER([UserName]) AS NVARCHAR(256)) PERSISTED;
IF COL_LENGTH('dbo.AspNetUsers', 'NormalizedEmail') IS NULL
    ALTER TABLE dbo.AspNetUsers ADD NormalizedEmail AS CAST(UPPER([Email]) AS NVARCHAR(256)) PERSISTED;
IF COL_LENGTH('dbo.AspNetUsers', 'ConcurrencyStamp') IS NULL
    ALTER TABLE dbo.AspNetUsers ADD ConcurrencyStamp NVARCHAR(MAX) NULL;
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UserNameIndex' AND object_id = OBJECT_ID('dbo.AspNetUsers'))
    CREATE UNIQUE INDEX UserNameIndex ON dbo.AspNetUsers (NormalizedUserName);  -- UserName is NOT NULL, so no filter is needed
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'EmailIndex' AND object_id = OBJECT_ID('dbo.AspNetUsers'))
    CREATE INDEX EmailIndex ON dbo.AspNetUsers (NormalizedEmail);
GO

/* ---------- AspNetRoles ---------- */
IF COL_LENGTH('dbo.AspNetRoles', 'NormalizedName') IS NULL
    ALTER TABLE dbo.AspNetRoles ADD NormalizedName AS CAST(UPPER([Name]) AS NVARCHAR(256)) PERSISTED;
IF COL_LENGTH('dbo.AspNetRoles', 'ConcurrencyStamp') IS NULL
    ALTER TABLE dbo.AspNetRoles ADD ConcurrencyStamp NVARCHAR(MAX) NULL;
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'RoleNameIndex' AND object_id = OBJECT_ID('dbo.AspNetRoles'))
    CREATE UNIQUE INDEX RoleNameIndex ON dbo.AspNetRoles (NormalizedName);  -- Name is NOT NULL
GO

/* ---------- AspNetUserLogins ---------- */
IF COL_LENGTH('dbo.AspNetUserLogins', 'ProviderDisplayName') IS NULL
    ALTER TABLE dbo.AspNetUserLogins ADD ProviderDisplayName NVARCHAR(MAX) NULL;
GO

/* ---------- New Core Identity tables ---------- */
IF OBJECT_ID('dbo.AspNetRoleClaims') IS NULL
CREATE TABLE dbo.AspNetRoleClaims (
    Id         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_AspNetRoleClaims PRIMARY KEY,
    RoleId     NVARCHAR(128) NOT NULL CONSTRAINT FK_AspNetRoleClaims_AspNetRoles REFERENCES dbo.AspNetRoles (Id) ON DELETE CASCADE,
    ClaimType  NVARCHAR(MAX) NULL,
    ClaimValue NVARCHAR(MAX) NULL
);
IF OBJECT_ID('dbo.AspNetUserTokens') IS NULL
CREATE TABLE dbo.AspNetUserTokens (
    UserId        NVARCHAR(128) NOT NULL CONSTRAINT FK_AspNetUserTokens_AspNetUsers REFERENCES dbo.AspNetUsers (Id) ON DELETE CASCADE,
    LoginProvider NVARCHAR(128) NOT NULL,
    Name          NVARCHAR(128) NOT NULL,
    Value         NVARCHAR(MAX) NULL,
    CONSTRAINT PK_AspNetUserTokens PRIMARY KEY (UserId, LoginProvider, Name)
);
GO

/* ---------- Refresh tokens (new: replaces the legacy "token = userId" scheme) ---------- */
IF OBJECT_ID('dbo.refreshTokens') IS NULL
CREATE TABLE dbo.refreshTokens (
    refreshTokenId  BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_refreshTokens PRIMARY KEY,
    userSecId       NVARCHAR(128) NOT NULL CONSTRAINT FK_refreshTokens_AspNetUsers REFERENCES dbo.AspNetUsers (Id) ON DELETE CASCADE,
    tokenHash       NVARCHAR(128) NOT NULL,
    clientType      NVARCHAR(20)  NOT NULL,          -- 'web' | 'mobile'
    createdAtUtc    DATETIME2     NOT NULL CONSTRAINT DF_refreshTokens_createdAtUtc DEFAULT SYSUTCDATETIME(),
    expiresAtUtc    DATETIME2     NOT NULL,
    revokedAtUtc    DATETIME2     NULL,
    replacedByHash  NVARCHAR(128) NULL
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_refreshTokens_tokenHash')
    CREATE UNIQUE INDEX IX_refreshTokens_tokenHash ON dbo.refreshTokens (tokenHash);
GO

/* ---------- Idempotent survey submissions (new: retries from the mobile app never duplicate) ---------- */
IF OBJECT_ID('dbo.surveySubmissions') IS NULL
CREATE TABLE dbo.surveySubmissions (
    submissionId    UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_surveySubmissions PRIMARY KEY,
    visitId         BIGINT NOT NULL CONSTRAINT FK_surveySubmissions_visits REFERENCES dbo.visits (visitId),
    employeeId      BIGINT NOT NULL,
    receivedAtUtc   DATETIME2 NOT NULL CONSTRAINT DF_surveySubmissions_receivedAtUtc DEFAULT SYSUTCDATETIME(),
    resultStatus    NVARCHAR(20) NOT NULL
);
GO
