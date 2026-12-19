CREATE TABLE [dbo].[presentationForms] (
    [presentationFormId]     BIGINT         NOT NULL,
    [presentationFormName]   NVARCHAR (255) NULL,
    [presentationFormNameEN] VARCHAR (255)  NULL,
    [isReportForm]           BIT            CONSTRAINT [DF_Table1_isReportFormat] DEFAULT ((1)) NOT NULL,
    [isActive]               BIT            CONSTRAINT [DF_presentationForms_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]                NVARCHAR (255) NULL,
    CONSTRAINT [PK_presentationForms] PRIMARY KEY CLUSTERED ([presentationFormId] ASC)
);


GO

