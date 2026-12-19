CREATE TABLE [dbo].[questions] (
    [questionId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [dependQuestionId]  BIGINT         CONSTRAINT [DF_questions_dependQuestionId] DEFAULT ((0)) NULL,
    [questionText]      NVARCHAR (255) NOT NULL,
    [questionTextEN]    VARCHAR (255)  NOT NULL,
    [questionShortText] NVARCHAR (50)  NOT NULL,
    [questionTypeId]    BIGINT         NOT NULL,
    [answerFormatId]    BIGINT         NOT NULL,
    [choiceListId]      BIGINT         NULL,
    [isVisitLog]        BIT            CONSTRAINT [DF_questions_isVisitLog] DEFAULT ((1)) NOT NULL,
    [isAppRecord]       BIT            CONSTRAINT [DF_questions_isAppRecord] DEFAULT ((0)) NULL,
    [isActive]          BIT            CONSTRAINT [DF_questions_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]           NVARCHAR (255) NULL,
    CONSTRAINT [PK_questions] PRIMARY KEY CLUSTERED ([questionId] ASC),
    CONSTRAINT [FK_questions_choiceLists] FOREIGN KEY ([choiceListId]) REFERENCES [dbo].[choiceLists] ([choiceListId]),
    CONSTRAINT [FK_questions_dependQuestion] FOREIGN KEY ([dependQuestionId]) REFERENCES [dbo].[questions] ([questionId]),
    CONSTRAINT [FK_questions_questionAnswerFormats] FOREIGN KEY ([answerFormatId]) REFERENCES [dbo].[questionAnswerFormats] ([answerFormatId]),
    CONSTRAINT [FK_questions_questionTypes] FOREIGN KEY ([questionTypeId]) REFERENCES [dbo].[questionTypes] ([questionTypeId])
);


GO

