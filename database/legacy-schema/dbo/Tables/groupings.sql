CREATE TABLE [dbo].[groupings] (
    [groupingId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [groupingName]   NVARCHAR (255) NOT NULL,
    [groupingNameEN] VARCHAR (255)  NOT NULL,
    [groupingTypeId] BIGINT         NOT NULL,
    [isActive]       BIT            CONSTRAINT [DF_groupings_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_groupings] PRIMARY KEY CLUSTERED ([groupingId] ASC),
    CONSTRAINT [FK_groupings_groupingTypes] FOREIGN KEY ([groupingTypeId]) REFERENCES [dbo].[groupingTypes] ([groupingTypeId])
);


GO

