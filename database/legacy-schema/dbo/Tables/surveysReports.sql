CREATE TABLE [dbo].[surveysReports] (
    [surveyReportId] BIGINT IDENTITY (1, 1) NOT NULL,
    [reportId]       BIGINT NOT NULL,
    [surveyId]       BIGINT NOT NULL,
    [isCoolerReport] BIT    CONSTRAINT [DF_surveysReports_isCoolerQuestion] DEFAULT ((0)) NULL,
    CONSTRAINT [PK_SurveyReports] PRIMARY KEY CLUSTERED ([surveyReportId] ASC),
    CONSTRAINT [FK_surveysReports_reports] FOREIGN KEY ([reportId]) REFERENCES [dbo].[reports] ([reportId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_surveysReports_surveys] FOREIGN KEY ([surveyId]) REFERENCES [dbo].[surveys] ([surveyId]),
    CONSTRAINT [UNQ_surveysReports] UNIQUE NONCLUSTERED ([reportId] ASC, [surveyId] ASC)
);


GO

