CREATE TABLE [dbo].[outletTypesSegments] (
    [outletTypeId] BIGINT NOT NULL,
    [segmentId]    BIGINT NOT NULL,
    CONSTRAINT [PK_outletTypesSegments] PRIMARY KEY CLUSTERED ([outletTypeId] ASC, [segmentId] ASC),
    CONSTRAINT [FK_outletTypesSegments_outletTypes] FOREIGN KEY ([outletTypeId]) REFERENCES [dbo].[outletTypes] ([outletTypeId]),
    CONSTRAINT [FK_outletTypesSegments_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId])
);


GO

