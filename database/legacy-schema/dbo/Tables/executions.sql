CREATE TABLE [dbo].[executions] (
    [executionId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [executionName]      NVARCHAR (255) NOT NULL,
    [executionNameEN]    VARCHAR (255)  NOT NULL,
    [campaignId]         BIGINT         NOT NULL,
    [fromPeriodId]       BIGINT         NULL,
    [toPeriodId]         BIGINT         NULL,
    [fromScheduleId]     BIGINT         NULL,
    [toScheduleId]       BIGINT         NULL,
    [fromDate]           DATE           NULL,
    [toDate]             DATE           NULL,
    [executionStartTime] DATETIME       NOT NULL,
    [executionEndTime]   DATETIME       NULL,
    [statusId]           BIGINT         CONSTRAINT [DF_executions_executionStatus] DEFAULT ((22)) NOT NULL,
    [intervalTypeId]     BIGINT         NOT NULL,
    [isAutomatic]        BIT            NULL,
    [isPublished]        BIT            CONSTRAINT [DF_executions_isPublished] DEFAULT ((1)) NOT NULL,
    [publishNotes]       NVARCHAR (MAX) NULL,
    [headerNotes]        NVARCHAR (255) NULL,
    [isActive]           BIT            CONSTRAINT [DF_executions_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_executions] PRIMARY KEY CLUSTERED ([executionId] ASC),
    CONSTRAINT [FK_executions_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_executions_intervalTypes] FOREIGN KEY ([intervalTypeId]) REFERENCES [dbo].[intervalTypes] ([intervalTypeId]),
    CONSTRAINT [FK_executions_periodsFrom] FOREIGN KEY ([fromPeriodId]) REFERENCES [dbo].[periods] ([periodId]),
    CONSTRAINT [FK_executions_periodsTo] FOREIGN KEY ([toPeriodId]) REFERENCES [dbo].[periods] ([periodId]),
    CONSTRAINT [FK_executions_schedulesFrom] FOREIGN KEY ([fromScheduleId]) REFERENCES [dbo].[schedules] ([scheduleId]),
    CONSTRAINT [FK_executions_schedulesTo] FOREIGN KEY ([toScheduleId]) REFERENCES [dbo].[schedules] ([scheduleId]),
    CONSTRAINT [FK_executions_statuses] FOREIGN KEY ([statusId]) REFERENCES [dbo].[statuses] ([statusId])
);


GO

