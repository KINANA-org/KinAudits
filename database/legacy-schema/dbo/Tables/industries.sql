CREATE TABLE [dbo].[industries] (
    [industryId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [industryName]   NVARCHAR (255) NOT NULL,
    [industryNameEN] VARCHAR (255)  NOT NULL,
    [isActive]       BIT            CONSTRAINT [DF_industries_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_industries] PRIMARY KEY CLUSTERED ([industryId] ASC)
);


GO

