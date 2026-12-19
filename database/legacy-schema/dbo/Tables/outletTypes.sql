CREATE TABLE [dbo].[outletTypes] (
    [outletTypeId]     BIGINT         NOT NULL,
    [outletTypeName]   NVARCHAR (255) NOT NULL,
    [outletTypeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]         BIT            CONSTRAINT [DF_outletTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_outletTypes] PRIMARY KEY CLUSTERED ([outletTypeId] ASC)
);


GO

