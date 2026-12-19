CREATE TABLE [dbo].[manufacturersSurveys] (
    [surveyAnswerId]   BIGINT         IDENTITY (1, 1) NOT NULL,
    [surveyQuestionId] BIGINT         NOT NULL,
    [visitId]          BIGINT         NOT NULL,
    [coolerEntityNo]   BIGINT         NULL,
    [answer]           NVARCHAR (255) NOT NULL,
    [answerEN]         NVARCHAR (255) NOT NULL,
    [isCoolerAnswer]   BIT            CONSTRAINT [DF_manufacturersSurveys_isCoolerAnswer] DEFAULT ((0)) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_manufacturersSurveys] PRIMARY KEY CLUSTERED ([surveyAnswerId] ASC),
    CONSTRAINT [FK_manufacturersSurveys_manufacturersQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[manufacturersQuestions] ([surveyQuestionId]),
    CONSTRAINT [FK_manufacturersSurveys_visits] FOREIGN KEY ([visitId]) REFERENCES [dbo].[visits] ([visitId]),
    CONSTRAINT [UNQ_manufacturersSurveys] UNIQUE NONCLUSTERED ([surveyQuestionId] ASC, [visitId] ASC, [coolerEntityNo] ASC)
);


GO

