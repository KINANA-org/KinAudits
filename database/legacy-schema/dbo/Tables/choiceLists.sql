CREATE TABLE [dbo].[choiceLists] (
    [choiceListId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [choiceListName]   NVARCHAR (255) NOT NULL,
    [choiceListNameEN] VARCHAR (255)  NULL,
    [isAppRecord]      BIT            CONSTRAINT [DF_choiceLists_isAppRecord] DEFAULT ((0)) NOT NULL,
    [isActive]         BIT            CONSTRAINT [DF_choiceLists_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_choiceLists] PRIMARY KEY CLUSTERED ([choiceListId] ASC)
);


GO

