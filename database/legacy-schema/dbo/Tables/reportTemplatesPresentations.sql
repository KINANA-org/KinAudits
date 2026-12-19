CREATE TABLE [dbo].[reportTemplatesPresentations] (
    [reportTemplateId]   BIGINT         NOT NULL,
    [presentationFormId] BIGINT         NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_reportTemplatesPresentations] PRIMARY KEY CLUSTERED ([reportTemplateId] ASC, [presentationFormId] ASC),
    CONSTRAINT [FK_reportTemplatesPresentations_presentationForms] FOREIGN KEY ([presentationFormId]) REFERENCES [dbo].[presentationForms] ([presentationFormId]),
    CONSTRAINT [FK_reportTemplatesPresentations_reportTemplates] FOREIGN KEY ([reportTemplateId]) REFERENCES [dbo].[reportTemplates] ([reportTemplateId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

