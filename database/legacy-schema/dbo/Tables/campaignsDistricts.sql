CREATE TABLE [dbo].[campaignsDistricts] (
    [campaignDistrictId] BIGINT IDENTITY (1, 1) NOT NULL,
    [campaignId]         BIGINT NOT NULL,
    [districtId]         BIGINT NOT NULL,
    CONSTRAINT [PK_campaignsDistricts_1] PRIMARY KEY CLUSTERED ([campaignDistrictId] ASC),
    CONSTRAINT [FK_campaignsDistricts_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsDistricts_districts] FOREIGN KEY ([districtId]) REFERENCES [dbo].[districts] ([districtId]),
    CONSTRAINT [UNQ_campaignsDistricts] UNIQUE NONCLUSTERED ([campaignId] ASC, [districtId] ASC)
);


GO

