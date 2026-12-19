CREATE TABLE [dbo].[campaignsManufacturers] (
    [campaignManufacturerId] BIGINT IDENTITY (1, 1) NOT NULL,
    [campaignId]             BIGINT NOT NULL,
    [manufacturerId]         BIGINT NOT NULL,
    CONSTRAINT [PK_campaignsManufacturers_1] PRIMARY KEY CLUSTERED ([campaignManufacturerId] ASC),
    CONSTRAINT [FK_campaignsManufacturers_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsManufacturers_manufacturers] FOREIGN KEY ([manufacturerId]) REFERENCES [dbo].[manufacturers] ([manufacturerId]),
    CONSTRAINT [UNQ_campaignsManufacturers] UNIQUE NONCLUSTERED ([campaignId] ASC, [manufacturerId] ASC)
);


GO

