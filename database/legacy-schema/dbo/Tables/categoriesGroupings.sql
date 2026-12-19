CREATE TABLE [dbo].[categoriesGroupings] (
    [groupingId] BIGINT         NOT NULL,
    [categoryId] BIGINT         NOT NULL,
    [tempName]   NVARCHAR (255) NOT NULL,
    [tempNameEN] VARCHAR (255)  NOT NULL,
    [isActive]   BIT            CONSTRAINT [DF_categoriesGroupings_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]    NVARCHAR (255) NULL,
    CONSTRAINT [PK_categoriesGroupings] PRIMARY KEY CLUSTERED ([groupingId] ASC, [categoryId] ASC),
    CONSTRAINT [FK_categoriesGroupings_categories] FOREIGN KEY ([categoryId]) REFERENCES [dbo].[categories] ([categoryId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_categoriesGroupings_groupings] FOREIGN KEY ([groupingId]) REFERENCES [dbo].[groupings] ([groupingId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

