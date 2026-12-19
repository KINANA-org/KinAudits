CREATE TABLE [dbo].[customerUsers] (
    [customerUserId]       BIGINT         IDENTITY (1, 1) NOT NULL,
    [customerUserFullName] NVARCHAR (255) NOT NULL,
    [customerId]           BIGINT         NOT NULL,
    [mobileNo1]            NVARCHAR (255) NOT NULL,
    [mobileNo2]            NVARCHAR (255) NULL,
    [email]                NVARCHAR (255) NOT NULL,
    [jobTitle]             NVARCHAR (255) NULL,
    [userSecId]            NVARCHAR (128) NOT NULL,
    [isActive]             BIT            CONSTRAINT [DF_customerUsers_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]              NVARCHAR (255) NULL,
    CONSTRAINT [PK_customerUsers] PRIMARY KEY CLUSTERED ([customerUserId] ASC),
    CONSTRAINT [FK_customerUsers_AspNetUsers] FOREIGN KEY ([userSecId]) REFERENCES [dbo].[AspNetUsers] ([Id]),
    CONSTRAINT [FK_customerUsers_customers] FOREIGN KEY ([customerId]) REFERENCES [dbo].[customers] ([customerId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

