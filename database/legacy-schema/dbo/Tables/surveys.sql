CREATE TABLE [dbo].[surveys] (
    [surveyId]     BIGINT         NOT NULL,
    [surveyName]   NVARCHAR (255) NOT NULL,
    [surveyNameEN] VARCHAR (255)  NOT NULL,
    [surveyKey]    NVARCHAR (50)  NULL,
    [isActive]     BIT            CONSTRAINT [DF_surveys_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_surveys] PRIMARY KEY CLUSTERED ([surveyId] ASC)
);


GO

