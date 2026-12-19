CREATE TABLE [dbo].[questionTypes] (
    [questionTypeId]       BIGINT         NOT NULL,
    [questionTypeName]     NVARCHAR (255) NOT NULL,
    [questionTypeNameEN]   VARCHAR (255)  NOT NULL,
    [answerExpectedLength] BIGINT         NULL,
    [isActive]             BIT            CONSTRAINT [DF_questionTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]              NVARCHAR (255) NULL,
    CONSTRAINT [PK_questionTypes] PRIMARY KEY CLUSTERED ([questionTypeId] ASC)
);


GO

