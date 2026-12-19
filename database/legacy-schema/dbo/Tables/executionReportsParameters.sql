CREATE TABLE [dbo].[executionReportsParameters] (
    [reportInstanceId] BIGINT         NOT NULL,
    [parameterId]      BIGINT         NOT NULL,
    [parameterValue]   NVARCHAR (MAX) NOT NULL,
    CONSTRAINT [PK_executionReportsParameters] PRIMARY KEY CLUSTERED ([reportInstanceId] ASC, [parameterId] ASC),
    CONSTRAINT [FK_executionReportsParameters_executionReportsInstances] FOREIGN KEY ([reportInstanceId]) REFERENCES [dbo].[executionReportsInstances] ([reportInstanceId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_executionReportsParameters_parameters] FOREIGN KEY ([parameterId]) REFERENCES [dbo].[parameters] ([parameterId])
);


GO

