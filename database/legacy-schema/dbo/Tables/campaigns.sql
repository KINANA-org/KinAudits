CREATE TABLE [dbo].[campaigns] (
    [campaignId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [campaignName]   NVARCHAR (255) NOT NULL,
    [campaignNameEN] VARCHAR (255)  NOT NULL,
    [dealId]         BIGINT         NOT NULL,
    [reportScopeId]  BIGINT         CONSTRAINT [DF_campaigns_reportScopeId] DEFAULT ((2)) NOT NULL,
    [isPublished]    BIT            CONSTRAINT [DF_campaigns_isPublished] DEFAULT ((1)) NOT NULL,
    [publishNotes]   NVARCHAR (MAX) NULL,
    [isConfigured]   BIT            CONSTRAINT [DF_campaigns_isCompleted] DEFAULT ((0)) NOT NULL,
    [isActive]       BIT            CONSTRAINT [DF_campaigns_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_campaigns] PRIMARY KEY CLUSTERED ([campaignId] ASC),
    CONSTRAINT [FK_campaigns_deals] FOREIGN KEY ([dealId]) REFERENCES [dbo].[deals] ([dealId]),
    CONSTRAINT [FK_campaigns_reportScopes] FOREIGN KEY ([reportScopeId]) REFERENCES [dbo].[reportScopes] ([reportScopeId])
);


GO

