CREATE TABLE [dbo].[periods] (
    [periodId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [periodName]   NVARCHAR (255) NOT NULL,
    [periodNameEN] VARCHAR (255)  NOT NULL,
    [campaignId]   BIGINT         NOT NULL,
    [fromDate]     DATETIME       NOT NULL,
    [toDate]       DATETIME       NOT NULL,
    [isPublished]  BIT            CONSTRAINT [DF_periods_isPublished] DEFAULT ((1)) NOT NULL,
    [publishNotes] NVARCHAR (MAX) NULL,
    [isActive]     BIT            CONSTRAINT [DF_periods_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_periods] PRIMARY KEY CLUSTERED ([periodId] ASC),
    CONSTRAINT [FK_periods_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

