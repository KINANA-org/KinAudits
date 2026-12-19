CREATE TABLE [dbo].[brandsSurveys] (
    [surveyAnswerId]   BIGINT         IDENTITY (1, 1) NOT NULL,
    [surveyQuestionId] BIGINT         NOT NULL,
    [visitId]          BIGINT         NOT NULL,
    [answer]           NVARCHAR (255) NOT NULL,
    [answerEN]         NVARCHAR (255) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_brandsSurveys] PRIMARY KEY CLUSTERED ([surveyAnswerId] ASC),
    CONSTRAINT [FK_brandsSurveys_brandsQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[brandsQuestions] ([surveyQuestionId]),
    CONSTRAINT [FK_brandsSurveys_visits] FOREIGN KEY ([visitId]) REFERENCES [dbo].[visits] ([visitId]),
    CONSTRAINT [UNQ_brandsSurveys] UNIQUE NONCLUSTERED ([surveyQuestionId] ASC, [visitId] ASC)
);


GO

