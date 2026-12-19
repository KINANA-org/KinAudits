CREATE TABLE [dbo].[campaignsExportFormats] (
    [campaignId]     BIGINT NOT NULL,
    [exportFormatId] BIGINT NOT NULL,
    [isPublished]    BIT    CONSTRAINT [DF_campaignsExportFormats_isPublished] DEFAULT ((0)) NOT NULL,
    CONSTRAINT [PK_campaignsExportFormats] PRIMARY KEY CLUSTERED ([exportFormatId] ASC, [campaignId] ASC),
    CONSTRAINT [FK_campaignsExportFormats_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsExportFormats_exportFormats] FOREIGN KEY ([exportFormatId]) REFERENCES [dbo].[exportFormats] ([exportFormatId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

