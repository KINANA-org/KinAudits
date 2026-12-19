CREATE TABLE [dbo].[tempOutletsSegments] (
    [tempOutletId] BIGINT NOT NULL,
    [segmentId]    BIGINT NOT NULL,
    CONSTRAINT [PK_tempOutletsSegments] PRIMARY KEY CLUSTERED ([tempOutletId] ASC, [segmentId] ASC),
    CONSTRAINT [FK_tempOutletsSegments_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId]),
    CONSTRAINT [FK_tempOutletsSegments_tempOutlets] FOREIGN KEY ([tempOutletId]) REFERENCES [dbo].[tempOutlets] ([tempOutletId])
);


GO

