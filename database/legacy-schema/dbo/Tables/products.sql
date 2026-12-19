CREATE TABLE [dbo].[products] (
    [productId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [packId]        BIGINT         NOT NULL,
    [categoryId]    BIGINT         NOT NULL,
    [brandId]       BIGINT         NOT NULL,
    [productName]   NVARCHAR (255) NULL,
    [productNameEN] VARCHAR (255)  NULL,
    [productAlias]  NVARCHAR (255) NULL,
    [isActive]      BIT            CONSTRAINT [DF_products_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]       NVARCHAR (255) NULL,
    CONSTRAINT [PK_products] PRIMARY KEY CLUSTERED ([productId] ASC),
    CONSTRAINT [FK_products_brands] FOREIGN KEY ([brandId]) REFERENCES [dbo].[brands] ([brandId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_products_categories] FOREIGN KEY ([categoryId]) REFERENCES [dbo].[categories] ([categoryId]),
    CONSTRAINT [FK_products_packs] FOREIGN KEY ([packId]) REFERENCES [dbo].[packs] ([packId]),
    CONSTRAINT [UNQ_products_properties] UNIQUE NONCLUSTERED ([brandId] ASC, [packId] ASC, [categoryId] ASC)
);


GO

