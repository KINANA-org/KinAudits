CREATE TABLE [dbo].[campaignsProducts] (
    [campaignProductId] BIGINT IDENTITY (1, 1) NOT NULL,
    [campaignId]        BIGINT NOT NULL,
    [productId]         BIGINT NOT NULL,
    CONSTRAINT [PK_campaignsProducts_1] PRIMARY KEY CLUSTERED ([campaignProductId] ASC),
    CONSTRAINT [FK_campaignsProducts_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsProducts_products] FOREIGN KEY ([productId]) REFERENCES [dbo].[products] ([productId]),
    CONSTRAINT [UNQ_campaignsProducts] UNIQUE NONCLUSTERED ([campaignId] ASC, [productId] ASC)
);


GO

