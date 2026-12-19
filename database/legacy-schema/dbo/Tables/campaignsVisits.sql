CREATE TABLE [dbo].[campaignsVisits] (
    [campaignId]          BIGINT NOT NULL,
    [visitId]             BIGINT NOT NULL,
    [campaignDistrictId]  BIGINT NOT NULL,
    [campaignVisitFreqNo] BIGINT CONSTRAINT [DF_campaignsVisits_campaignVisitFreqNo] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_campaignsVisits] PRIMARY KEY CLUSTERED ([campaignId] ASC, [visitId] ASC),
    CONSTRAINT [FK_campaignsVisits_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsVisits_campaignsDistricts] FOREIGN KEY ([campaignDistrictId]) REFERENCES [dbo].[campaignsDistricts] ([campaignDistrictId]),
    CONSTRAINT [FK_campaignsVisits_visits] FOREIGN KEY ([visitId]) REFERENCES [dbo].[visits] ([visitId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

