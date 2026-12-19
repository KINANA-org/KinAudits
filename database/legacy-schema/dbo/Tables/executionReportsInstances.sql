CREATE TABLE [dbo].[executionReportsInstances] (
    [reportInstanceId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [executionId]          BIGINT         NOT NULL,
    [reportSetId]          BIGINT         NOT NULL,
    [exportFormatId]       BIGINT         NOT NULL,
    [reportInstanceName]   NVARCHAR (255) NULL,
    [reportInstanceNameEN] VARCHAR (255)  NULL,
    [reportInstancePath]   NVARCHAR (MAX) NULL,
    [reportOrder]          BIGINT         NULL,
    [cityId]               BIGINT         NULL,
    [regionId]             BIGINT         NULL,
    [districtId]           BIGINT         NULL,
    [isPublished]          BIT            CONSTRAINT [DF_executionReportsInstances_isPublished] DEFAULT ((1)) NOT NULL,
    [isActive]             BIT            CONSTRAINT [DF_executionReportsInstances_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]              NVARCHAR (255) NULL,
    CONSTRAINT [PK_executionReportsInstances_1] PRIMARY KEY CLUSTERED ([reportInstanceId] ASC),
    CONSTRAINT [FK_executionReportsInstances_cities] FOREIGN KEY ([cityId]) REFERENCES [dbo].[cities] ([cityId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_executionReportsInstances_districts] FOREIGN KEY ([districtId]) REFERENCES [dbo].[districts] ([districtId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_executionReportsInstances_executions] FOREIGN KEY ([executionId]) REFERENCES [dbo].[executions] ([executionId]),
    CONSTRAINT [FK_executionReportsInstances_exportFormats] FOREIGN KEY ([exportFormatId]) REFERENCES [dbo].[exportFormats] ([exportFormatId]),
    CONSTRAINT [FK_executionReportsInstances_regions] FOREIGN KEY ([regionId]) REFERENCES [dbo].[regions] ([regionId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_executionReportsInstances_reportSets] FOREIGN KEY ([reportSetId]) REFERENCES [dbo].[reportSets] ([reportSetId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [UNQ_executionReportsInstances] UNIQUE NONCLUSTERED ([reportSetId] ASC, [executionId] ASC, [exportFormatId] ASC, [cityId] ASC, [regionId] ASC, [districtId] ASC)
);


GO

