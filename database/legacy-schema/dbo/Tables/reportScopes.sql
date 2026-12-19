CREATE TABLE [dbo].[reportScopes] (
    [reportScopeId]     BIGINT         NOT NULL,
    [reportScopeName]   NVARCHAR (255) NOT NULL,
    [reportScopeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]          BIT            CONSTRAINT [DF_reportScopes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]           NVARCHAR (255) NULL,
    CONSTRAINT [PK_reportScopes] PRIMARY KEY CLUSTERED ([reportScopeId] ASC)
);


GO

