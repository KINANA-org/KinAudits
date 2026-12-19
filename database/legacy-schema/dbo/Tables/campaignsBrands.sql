CREATE TABLE [dbo].[campaignsBrands] (
    [campaignBrandId] BIGINT IDENTITY (1, 1) NOT NULL,
    [campaignId]      BIGINT NOT NULL,
    [brandId]         BIGINT NOT NULL,
    CONSTRAINT [PK_campaignsBrands] PRIMARY KEY CLUSTERED ([campaignBrandId] ASC),
    CONSTRAINT [FK_campaignsBrands_brands] FOREIGN KEY ([brandId]) REFERENCES [dbo].[brands] ([brandId]),
    CONSTRAINT [FK_campaignsBrands_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [UNQ_campaignsBrands] UNIQUE NONCLUSTERED ([brandId] ASC, [campaignId] ASC)
);


GO

