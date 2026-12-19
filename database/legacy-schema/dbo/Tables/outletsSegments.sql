CREATE TABLE [dbo].[outletsSegments] (
    [outletId]  BIGINT NOT NULL,
    [segmentId] BIGINT NOT NULL,
    CONSTRAINT [PK_outletsSegments] PRIMARY KEY CLUSTERED ([outletId] ASC, [segmentId] ASC),
    CONSTRAINT [FK_outletsSegments_outlets] FOREIGN KEY ([outletId]) REFERENCES [dbo].[outlets] ([outletId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_outletsSegments_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

