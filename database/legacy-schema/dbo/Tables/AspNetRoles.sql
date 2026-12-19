CREATE TABLE [dbo].[AspNetRoles] (
    [Id]          NVARCHAR (128) NOT NULL,
    [Name]        NVARCHAR (256) NOT NULL,
    [displayName] NVARCHAR (256) NULL,
    [isActive]    BIT            CONSTRAINT [DF_AspNetRoles_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_dbo.AspNetRoles] PRIMARY KEY CLUSTERED ([Id] ASC)
);


GO

