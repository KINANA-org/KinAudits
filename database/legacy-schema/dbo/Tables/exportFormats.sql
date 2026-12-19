CREATE TABLE [dbo].[exportFormats] (
    [exportFormatId]     BIGINT         NOT NULL,
    [exportFormatName]   NVARCHAR (255) NOT NULL,
    [exportFormatNameEN] VARCHAR (255)  NOT NULL,
    [exportFormatKey]    VARCHAR (100)  NOT NULL,
    [isReportFormat]     BIT            CONSTRAINT [DF_exportFormats_isReportFormat] DEFAULT ((1)) NOT NULL,
    [isActive]           BIT            CONSTRAINT [DF_exportFormats_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_exportFormats] PRIMARY KEY CLUSTERED ([exportFormatId] ASC)
);


GO

