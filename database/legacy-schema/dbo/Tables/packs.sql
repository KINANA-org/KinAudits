CREATE TABLE [dbo].[packs] (
    [packId]      BIGINT         IDENTITY (1, 1) NOT NULL,
    [packSize]    FLOAT (53)     NOT NULL,
    [sizeUnitId]  BIGINT         NOT NULL,
    [packUseId]   BIGINT         NOT NULL,
    [packTypeId]  BIGINT         NOT NULL,
    [roundedSize] FLOAT (53)     NOT NULL,
    [isActive]    BIT            CONSTRAINT [DF_packs_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]     NVARCHAR (255) NULL,
    CONSTRAINT [PK_packs] PRIMARY KEY CLUSTERED ([packId] ASC),
    CONSTRAINT [FK_packs_packSizeUnits] FOREIGN KEY ([sizeUnitId]) REFERENCES [dbo].[packSizeUnits] ([sizeUnitId]),
    CONSTRAINT [FK_packs_packTypes] FOREIGN KEY ([packTypeId]) REFERENCES [dbo].[packTypes] ([packTypeId]),
    CONSTRAINT [FK_packs_packUses] FOREIGN KEY ([packUseId]) REFERENCES [dbo].[packUses] ([packUseId]),
    CONSTRAINT [UNQ_packs_properties] UNIQUE NONCLUSTERED ([packSize] ASC, [sizeUnitId] ASC, [packTypeId] ASC, [packUseId] ASC)
);


GO

