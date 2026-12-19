CREATE TABLE [dbo].[groupingTypes] (
    [groupingTypeId]     BIGINT         NOT NULL,
    [groupingTypeName]   NVARCHAR (255) NOT NULL,
    [groupingTypeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]           BIT            CONSTRAINT [DF_groupingTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_groupingTypes] PRIMARY KEY CLUSTERED ([groupingTypeId] ASC)
);


GO

