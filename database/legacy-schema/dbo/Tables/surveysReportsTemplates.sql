CREATE TABLE [dbo].[surveysReportsTemplates] (
    [surveyReportId]   BIGINT NOT NULL,
    [reportTemplateId] BIGINT NOT NULL,
    CONSTRAINT [PK_surveysReportsTemplates] PRIMARY KEY CLUSTERED ([surveyReportId] ASC, [reportTemplateId] ASC),
    CONSTRAINT [FK_surveysReportsTemplates_reportTemplates] FOREIGN KEY ([reportTemplateId]) REFERENCES [dbo].[reportTemplates] ([reportTemplateId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_surveysReportsTemplates_surveysReports] FOREIGN KEY ([surveyReportId]) REFERENCES [dbo].[surveysReports] ([surveyReportId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

