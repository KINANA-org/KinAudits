CREATE TABLE [dbo].[statuses] (
    [statusId]     BIGINT         NOT NULL,
    [statusName]   NVARCHAR (255) NOT NULL,
    [statusNameEN] VARCHAR (255)  NOT NULL,
    [statusTypeId] BIGINT         NOT NULL,
    [isActive]     BIT            CONSTRAINT [DF_statuses_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_statuses] PRIMARY KEY CLUSTERED ([statusId] ASC),
    CONSTRAINT [FK_statuses_statusTypes] FOREIGN KEY ([statusTypeId]) REFERENCES [dbo].[statusTypes] ([statusTypeId])
);


GO

