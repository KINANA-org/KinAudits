CREATE TABLE [dbo].[reportTypes] (
    [reportTypeId]     BIGINT         NOT NULL,
    [reportTypeName]   NVARCHAR (255) NOT NULL,
    [reportTypeNameEN] VARCHAR (255)  NOT NULL,
    [hasAnswerChoices] BIT            CONSTRAINT [DF_reportTypes_hasAnswerChoices] DEFAULT ((0)) NULL,
    [minQuestions]     BIGINT         CONSTRAINT [DF_reportTypes_maxQuestions1] DEFAULT ((1)) NOT NULL,
    [maxQuestions]     BIGINT         CONSTRAINT [DF_reportTypes_minQuestions] DEFAULT ((0)) NOT NULL,
    [isAppVisible]     BIT            NOT NULL,
    [isActive]         BIT            CONSTRAINT [DF_reportTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_reportTypes] PRIMARY KEY CLUSTERED ([reportTypeId] ASC)
);


GO

