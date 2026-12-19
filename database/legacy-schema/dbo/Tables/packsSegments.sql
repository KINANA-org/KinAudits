CREATE TABLE [dbo].[packsSegments] (
    [segmentId] BIGINT NOT NULL,
    [packId]    BIGINT NOT NULL,
    [isActive]  BIT    CONSTRAINT [DF_segmentsPacks_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_packsSegments] PRIMARY KEY CLUSTERED ([segmentId] ASC, [packId] ASC),
    CONSTRAINT [FK_packsSegments_packs] FOREIGN KEY ([packId]) REFERENCES [dbo].[packs] ([packId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_packsSegments_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

