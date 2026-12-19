CREATE TABLE [dbo].[surveysQuestions] (
    [surveyId]         BIGINT NOT NULL,
    [questionId]       BIGINT NOT NULL,
    [questionOrder]    BIGINT CONSTRAINT [DF_surveysQuestions_questionOrder] DEFAULT ((0)) NOT NULL,
    [isCoolerQuestion] BIT    CONSTRAINT [DF_surveysQuestions_isCoolerQuestion] DEFAULT ((0)) NOT NULL,
    CONSTRAINT [PK_surveysQuestions] PRIMARY KEY CLUSTERED ([surveyId] ASC, [questionId] ASC),
    CONSTRAINT [FK_surveysQuestions_questions] FOREIGN KEY ([questionId]) REFERENCES [dbo].[questions] ([questionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_surveysQuestions_surveys] FOREIGN KEY ([surveyId]) REFERENCES [dbo].[surveys] ([surveyId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

