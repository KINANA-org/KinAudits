CREATE TABLE [dbo].[reportSetsExecutions] (
    [reportSetId] BIGINT NOT NULL,
    [executionId] BIGINT NOT NULL,
    CONSTRAINT [PK_reportSetsExecutions] PRIMARY KEY CLUSTERED ([reportSetId] ASC, [executionId] ASC),
    CONSTRAINT [FK_reportSetsExecutions_executions] FOREIGN KEY ([executionId]) REFERENCES [dbo].[executions] ([executionId]),
    CONSTRAINT [FK_reportSetsExecutions_reportSets] FOREIGN KEY ([reportSetId]) REFERENCES [dbo].[reportSets] ([reportSetId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

