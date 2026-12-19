CREATE TABLE [dbo].[schedules] (
    [scheduleId] BIGINT         IDENTITY (1, 1) NOT NULL,
    [monthNo]    BIGINT         NOT NULL,
    [year]       BIGINT         NOT NULL,
    [isActive]   BIT            CONSTRAINT [DF_schedules_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]    NVARCHAR (255) NULL,
    CONSTRAINT [PK_schedules] PRIMARY KEY CLUSTERED ([scheduleId] ASC),
    CONSTRAINT [FK_schedules_monthes] FOREIGN KEY ([monthNo]) REFERENCES [dbo].[monthes] ([monthNo]),
    CONSTRAINT [UNQ_schedules_months_years] UNIQUE NONCLUSTERED ([monthNo] ASC, [year] ASC)
);


GO

