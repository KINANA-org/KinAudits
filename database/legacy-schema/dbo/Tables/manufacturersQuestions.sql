CREATE TABLE [dbo].[manufacturersQuestions] (
    [surveyQuestionId] BIGINT IDENTITY (1, 1) NOT NULL,
    [manufacturerId]   BIGINT NOT NULL,
    [questionId]       BIGINT NOT NULL,
    [isActive]         BIT    CONSTRAINT [DF_manufacturersQuestions_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_manufacturersQuestions] PRIMARY KEY CLUSTERED ([surveyQuestionId] ASC),
    CONSTRAINT [FK_manufacturersQuestions_manufacturers] FOREIGN KEY ([manufacturerId]) REFERENCES [dbo].[manufacturers] ([manufacturerId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_manufacturersQuestions_questions] FOREIGN KEY ([questionId]) REFERENCES [dbo].[questions] ([questionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [UNQ_manufacturersQuestionnaires] UNIQUE NONCLUSTERED ([questionId] ASC, [manufacturerId] ASC)
);


GO

