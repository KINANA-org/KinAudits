CREATE TABLE [dbo].[visits] (
    [visitId]      BIGINT         IDENTITY (1, 1) NOT NULL,
    [employeeId]   BIGINT         NOT NULL,
    [scheduleId]   BIGINT         NOT NULL,
    [outletId]     BIGINT         NOT NULL,
    [visitFreqNo]  BIGINT         CONSTRAINT [DF_visits_visitFreqNo] DEFAULT ((1)) NOT NULL,
    [assignedDate] DATETIME       NOT NULL,
    [deadlineDate] DATETIME       NULL,
    [isActive]     BIT            CONSTRAINT [DF_visits_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_visits_1] PRIMARY KEY CLUSTERED ([visitId] ASC),
    CONSTRAINT [FK_visits_employees] FOREIGN KEY ([employeeId]) REFERENCES [dbo].[employees] ([employeeId]),
    CONSTRAINT [FK_visits_outlets] FOREIGN KEY ([outletId]) REFERENCES [dbo].[outlets] ([outletId]),
    CONSTRAINT [FK_visits_schedules] FOREIGN KEY ([scheduleId]) REFERENCES [dbo].[schedules] ([scheduleId])
);


GO

