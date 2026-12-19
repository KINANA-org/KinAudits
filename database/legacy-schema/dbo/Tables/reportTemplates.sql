CREATE TABLE [dbo].[reportTemplates] (
    [reportTemplateId]  BIGINT         NOT NULL,
    [reportTemplateKey] NVARCHAR (255) NOT NULL,
    [surveyId]          BIGINT         NOT NULL,
    [reportTypeId]      BIGINT         NOT NULL,
    [isDefault]         BIT            CONSTRAINT [DF_reportTemplates_isDefault] DEFAULT ((1)) NOT NULL,
    [isActive]          BIT            CONSTRAINT [DF_reportTemplates_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]           NVARCHAR (255) NULL,
    CONSTRAINT [PK_reportTemplates] PRIMARY KEY CLUSTERED ([reportTemplateId] ASC),
    CONSTRAINT [FK_reportTemplates_reportTypes] FOREIGN KEY ([reportTypeId]) REFERENCES [dbo].[reportTypes] ([reportTypeId]),
    CONSTRAINT [FK_reportTemplates_surveys] FOREIGN KEY ([surveyId]) REFERENCES [dbo].[surveys] ([surveyId])
);


GO

