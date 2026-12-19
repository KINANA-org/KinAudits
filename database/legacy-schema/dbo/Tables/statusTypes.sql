CREATE TABLE [dbo].[statusTypes] (
    [statusTypeId]     BIGINT         NOT NULL,
    [statusTypeName]   NVARCHAR (255) NOT NULL,
    [statusTypeNameEN] VARCHAR (255)  NOT NULL,
    [isActive]         BIT            CONSTRAINT [DF_statusTypes_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]          NVARCHAR (255) NULL,
    CONSTRAINT [PK_statusTypes] PRIMARY KEY CLUSTERED ([statusTypeId] ASC)
);


GO

