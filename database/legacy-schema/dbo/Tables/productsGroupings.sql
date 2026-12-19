CREATE TABLE [dbo].[productsGroupings] (
    [groupingId] BIGINT         NOT NULL,
    [productId]  BIGINT         NOT NULL,
    [tempName]   NVARCHAR (255) NULL,
    [tempNameEN] VARCHAR (255)  NULL,
    [isActive]   BIT            CONSTRAINT [DF_productsGroupings_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]    NVARCHAR (255) NULL,
    CONSTRAINT [PK_productsGroupings] PRIMARY KEY CLUSTERED ([groupingId] ASC, [productId] ASC),
    CONSTRAINT [FK_productsGroupings_groupings] FOREIGN KEY ([groupingId]) REFERENCES [dbo].[groupings] ([groupingId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_productsGroupings_products] FOREIGN KEY ([productId]) REFERENCES [dbo].[products] ([productId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

