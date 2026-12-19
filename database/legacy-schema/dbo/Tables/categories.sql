CREATE TABLE [dbo].[categories] (
    [categoryId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [categoryName]      NVARCHAR (255) NOT NULL,
    [categoryNameEN]    VARCHAR (255)  NOT NULL,
    [categoryShortName] NVARCHAR (50)  NOT NULL,
    [classificationId]  BIGINT         NOT NULL,
    [isActive]          BIT            CONSTRAINT [DF_categories_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]           NVARCHAR (255) NULL,
    CONSTRAINT [PK_categories] PRIMARY KEY CLUSTERED ([categoryId] ASC),
    CONSTRAINT [FK_categories_classifications] FOREIGN KEY ([classificationId]) REFERENCES [dbo].[classifications] ([classificationId])
);


GO

