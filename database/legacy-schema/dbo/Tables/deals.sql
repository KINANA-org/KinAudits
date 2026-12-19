CREATE TABLE [dbo].[deals] (
    [dealId]          BIGINT         IDENTITY (1, 1) NOT NULL,
    [dealName]        NVARCHAR (255) NOT NULL,
    [dealNameEN]      VARCHAR (255)  NOT NULL,
    [customerId]      BIGINT         NOT NULL,
    [accessVisitLog]  BIT            CONSTRAINT [DF_deals_accessVisitLog] DEFAULT ((0)) NOT NULL,
    [monitorProgress] BIT            CONSTRAINT [DF_deals_monitorProgress] DEFAULT ((0)) NOT NULL,
    [autoReporting]   BIT            CONSTRAINT [DF_deals_autoReporting] DEFAULT ((1)) NOT NULL,
    [isPublished]     BIT            CONSTRAINT [DF_deals_isPublished] DEFAULT ((1)) NOT NULL,
    [publishNotes]    NVARCHAR (MAX) NULL,
    [isActive]        BIT            CONSTRAINT [DF_deals_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]         NVARCHAR (255) NULL,
    CONSTRAINT [PK_deals] PRIMARY KEY CLUSTERED ([dealId] ASC),
    CONSTRAINT [FK_deals_customers] FOREIGN KEY ([customerId]) REFERENCES [dbo].[customers] ([customerId])
);


GO

