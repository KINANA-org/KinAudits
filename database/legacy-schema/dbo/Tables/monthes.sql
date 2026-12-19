CREATE TABLE [dbo].[monthes] (
    [monthNo]     BIGINT        NOT NULL,
    [monthName]   NVARCHAR (20) NOT NULL,
    [monthNameEN] VARCHAR (20)  NOT NULL,
    CONSTRAINT [PK_monthes] PRIMARY KEY CLUSTERED ([monthNo] ASC)
);


GO

