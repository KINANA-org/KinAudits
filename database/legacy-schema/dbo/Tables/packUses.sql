CREATE TABLE [dbo].[packUses] (
    [packUseId]     BIGINT         NOT NULL,
    [packUseName]   NVARCHAR (255) NOT NULL,
    [packUseNameEN] VARCHAR (255)  NOT NULL,
    [isActive]      BIT            CONSTRAINT [DF_packUses_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]       NVARCHAR (255) NULL,
    CONSTRAINT [PK_packUses] PRIMARY KEY CLUSTERED ([packUseId] ASC)
);


GO

