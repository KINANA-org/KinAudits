CREATE TABLE [dbo].[questionAnswerFormats] (
    [answerFormatId]     BIGINT         NOT NULL,
    [answerFormatName]   NVARCHAR (255) NOT NULL,
    [answerFormatNameEN] VARCHAR (255)  NOT NULL,
    [isActive]           BIT            CONSTRAINT [DF_questionAnswerFormats_isActive_1] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_questionAnswerFormats] PRIMARY KEY CLUSTERED ([answerFormatId] ASC)
);


GO

