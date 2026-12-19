CREATE TABLE [dbo].[failureReasons] (
    [reasonCode]   BIGINT         NOT NULL,
    [reasonText]   NVARCHAR (255) NOT NULL,
    [reasonTextEN] VARCHAR (255)  NOT NULL,
    [isActive]     BIT            CONSTRAINT [DF_failureReasons_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_failureReasons] PRIMARY KEY CLUSTERED ([reasonCode] ASC)
);


GO

