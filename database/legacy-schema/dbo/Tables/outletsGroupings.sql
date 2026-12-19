CREATE TABLE [dbo].[outletsGroupings] (
    [groupingId] BIGINT         NOT NULL,
    [outletId]   BIGINT         NOT NULL,
    [tempName]   NVARCHAR (255) NULL,
    [tempNameEN] VARCHAR (255)  NULL,
    [isActive]   BIT            CONSTRAINT [DF_outletsGroupings_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]    NVARCHAR (255) NULL,
    CONSTRAINT [PK_outletsGroupings_1] PRIMARY KEY CLUSTERED ([groupingId] ASC, [outletId] ASC),
    CONSTRAINT [FK_outletsGroupings_groupings] FOREIGN KEY ([groupingId]) REFERENCES [dbo].[groupings] ([groupingId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_outletsGroupings_outlets] FOREIGN KEY ([outletId]) REFERENCES [dbo].[outlets] ([outletId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

