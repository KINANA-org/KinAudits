CREATE TABLE [dbo].[intervalTypes] (
    [intervalTypeId]     BIGINT         NOT NULL,
    [intervalTypeName]   NVARCHAR (255) NOT NULL,
    [intervalTypeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]           BIT            CONSTRAINT [DF_intervalTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_intervalTypes] PRIMARY KEY CLUSTERED ([intervalTypeId] ASC)
);


GO

