CREATE TABLE [dbo].[brandsQuestions] (
    [surveyQuestionId] BIGINT IDENTITY (1, 1) NOT NULL,
    [brandId]          BIGINT NOT NULL,
    [questionId]       BIGINT NOT NULL,
    [isActive]         BIT    CONSTRAINT [DF_brandsQuestions_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_brandsQuestions] PRIMARY KEY CLUSTERED ([surveyQuestionId] ASC),
    CONSTRAINT [FK_brandsQuestions_brands] FOREIGN KEY ([brandId]) REFERENCES [dbo].[brands] ([brandId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_brandsQuestions_questions] FOREIGN KEY ([questionId]) REFERENCES [dbo].[questions] ([questionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [UNQ_brandsQuestionnaires] UNIQUE NONCLUSTERED ([questionId] ASC, [brandId] ASC)
);


GO

