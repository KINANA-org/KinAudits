CREATE TABLE [dbo].[packTypes] (
    [packTypeId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [packTypeName]   NVARCHAR (255) NOT NULL,
    [packTypeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]       BIT            CONSTRAINT [DF_packTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_packTypes] PRIMARY KEY CLUSTERED ([packTypeId] ASC)
);


GO

