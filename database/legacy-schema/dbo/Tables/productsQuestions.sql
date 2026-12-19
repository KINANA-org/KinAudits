CREATE TABLE [dbo].[productsQuestions] (
    [surveyQuestionId] BIGINT IDENTITY (1, 1) NOT NULL,
    [productId]        BIGINT NOT NULL,
    [questionId]       BIGINT NOT NULL,
    [isActive]         BIT    CONSTRAINT [DF_productsQuestions_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_productsQuestions] PRIMARY KEY CLUSTERED ([surveyQuestionId] ASC),
    CONSTRAINT [FK_productsQuestions_products] FOREIGN KEY ([productId]) REFERENCES [dbo].[products] ([productId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_productsQuestions_questions] FOREIGN KEY ([questionId]) REFERENCES [dbo].[questions] ([questionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [UNQ_productsQuestionnaires] UNIQUE NONCLUSTERED ([productId] ASC, [questionId] ASC)
);


GO

