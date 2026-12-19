CREATE TABLE [dbo].[employees] (
    [employeeId]    BIGINT         IDENTITY (1, 1) NOT NULL,
    [supervisorId]  BIGINT         NULL,
    [employeeName]  NVARCHAR (255) NOT NULL,
    [idNo]          NVARCHAR (255) NULL,
    [userSecId]     NVARCHAR (128) NOT NULL,
    [address]       NVARCHAR (255) NULL,
    [mobileNo1]     NVARCHAR (255) NOT NULL,
    [mobileNo2]     NVARCHAR (255) NULL,
    [company]       NVARCHAR (255) NULL,
    [email]         NVARCHAR (255) NULL,
    [jobTitle]      NVARCHAR (255) NULL,
    [qualification] NVARCHAR (255) NULL,
    [hiringDate]    DATE           NULL,
    [isActive]      BIT            CONSTRAINT [DF_employees_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]       NVARCHAR (255) NULL,
    CONSTRAINT [PK_employees] PRIMARY KEY CLUSTERED ([employeeId] ASC),
    CONSTRAINT [FK_employees_AspNetUsers] FOREIGN KEY ([userSecId]) REFERENCES [dbo].[AspNetUsers] ([Id]),
    CONSTRAINT [FK_employees_supervisor] FOREIGN KEY ([supervisorId]) REFERENCES [dbo].[employees] ([employeeId])
);


GO

