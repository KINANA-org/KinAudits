CREATE TABLE [dbo].[visitDetails] (
    [visitId]           BIGINT         NOT NULL,
    [startTime]         DATETIME       NULL,
    [endTime]           DATETIME       NULL,
    [visitPicPath]      NVARCHAR (255) NULL,
    [eligibleFrom]      DATE           NULL,
    [statusId]          BIGINT         CONSTRAINT [DF_visitDetails_statusId] DEFAULT ((1)) NULL,
    [startLatitude]     FLOAT (53)     NULL,
    [endLatitude]       FLOAT (53)     NULL,
    [startLongitude]    FLOAT (53)     NULL,
    [endLongitude]      FLOAT (53)     NULL,
    [failureReasonCode] BIGINT         NULL,
    [remarks]           NVARCHAR (255) NULL,
    [surveyorComments]  NVARCHAR (255) NULL,
    CONSTRAINT [PK_visitDetails] PRIMARY KEY CLUSTERED ([visitId] ASC),
    CONSTRAINT [FK_visitDetails_failureReasons] FOREIGN KEY ([failureReasonCode]) REFERENCES [dbo].[failureReasons] ([reasonCode]),
    CONSTRAINT [FK_visitDetails_statuses] FOREIGN KEY ([statusId]) REFERENCES [dbo].[statuses] ([statusId]),
    CONSTRAINT [FK_visitDetails_visits] FOREIGN KEY ([visitId]) REFERENCES [dbo].[visits] ([visitId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

