CREATE TABLE [dbo].[productsSurveys] (
    [surveyAnswerId]   BIGINT         IDENTITY (1, 1) NOT NULL,
    [surveyQuestionId] BIGINT         NOT NULL,
    [visitId]          BIGINT         NOT NULL,
    [answer]           NVARCHAR (255) NOT NULL,
    [answerEN]         NVARCHAR (255) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_productsSurveys] PRIMARY KEY CLUSTERED ([surveyAnswerId] ASC),
    CONSTRAINT [FK_productsSurveys_productsQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[productsQuestions] ([surveyQuestionId]),
    CONSTRAINT [FK_productsSurveys_visits] FOREIGN KEY ([visitId]) REFERENCES [dbo].[visits] ([visitId]),
    CONSTRAINT [UNQ_productsSurveys] UNIQUE NONCLUSTERED ([surveyQuestionId] ASC, [visitId] ASC)
);


GO

