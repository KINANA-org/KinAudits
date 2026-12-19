CREATE TABLE [dbo].[reports] (
    [reportId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [reportName]   NVARCHAR (255) NOT NULL,
    [reportNameEN] VARCHAR (255)  NOT NULL,
    [reportTypeId] BIGINT         NOT NULL,
    [isAppRecord]  BIT            NOT NULL,
    [isDefault]    BIT            CONSTRAINT [DF_reports_isDefault] DEFAULT ((0)) NOT NULL,
    [isActive]     BIT            CONSTRAINT [DF_reports_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_reports] PRIMARY KEY CLUSTERED ([reportId] ASC),
    CONSTRAINT [FK_reports_reportTypes] FOREIGN KEY ([reportTypeId]) REFERENCES [dbo].[reportTypes] ([reportTypeId])
);


GO

