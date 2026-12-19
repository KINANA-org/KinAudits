CREATE TABLE [dbo].[reportsQuestions] (
    [reportId]           BIGINT NOT NULL,
    [questionId]         BIGINT NOT NULL,
    [isRequiredQuestion] BIT    CONSTRAINT [DF_reportsQuestions_isRequired] DEFAULT ((1)) NOT NULL,
    [questionOrder]      BIT    CONSTRAINT [DF_reportsQuestions_isRequiredQuestion1] DEFAULT ((0)) NOT NULL,
    CONSTRAINT [PK_reportsQuestions] PRIMARY KEY CLUSTERED ([reportId] ASC, [questionId] ASC),
    CONSTRAINT [FK_reportsQuestions_questions] FOREIGN KEY ([questionId]) REFERENCES [dbo].[questions] ([questionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_reportsQuestions_reports] FOREIGN KEY ([reportId]) REFERENCES [dbo].[reports] ([reportId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

