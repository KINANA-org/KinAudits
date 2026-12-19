CREATE TABLE [dbo].[outlets] (
    [outletId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [chainId]         BIGINT         CONSTRAINT [DF_outlets_chainId] DEFAULT ((-1)) NULL,
    [outletName]      NVARCHAR (255) NOT NULL,
    [outletNameEN]    VARCHAR (255)  NULL,
    [outletAddress]   NVARCHAR (255) NULL,
    [outletTypeId]    BIGINT         NULL,
    [creatorUserId]   NVARCHAR (128) NOT NULL,
    [outletTelNo]     NVARCHAR (255) NULL,
    [outletFax]       NVARCHAR (255) NULL,
    [contactPerson]   NVARCHAR (255) NULL,
    [contactTelNo]    NVARCHAR (255) NULL,
    [contactEmail]    NVARCHAR (255) NULL,
    [districtId]      BIGINT         NOT NULL,
    [coord_Lat]       FLOAT (53)     NULL,
    [coord_Long]      FLOAT (53)     NULL,
    [grade]           NVARCHAR (20)  NULL,
    [outletImagePath] NVARCHAR (255) NULL,
    [isActive]        BIT            CONSTRAINT [DF_outlets_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]         NVARCHAR (255) NULL,
    [creationDate]    DATETIME       CONSTRAINT [DF_outlets_creationDate] DEFAULT (getdate()) NULL,
    CONSTRAINT [PK_outlets] PRIMARY KEY CLUSTERED ([outletId] ASC),
    CONSTRAINT [FK_outlets_AspNetUsers] FOREIGN KEY ([creatorUserId]) REFERENCES [dbo].[AspNetUsers] ([Id]),
    CONSTRAINT [FK_outlets_chains] FOREIGN KEY ([chainId]) REFERENCES [dbo].[chains] ([chainId]),
    CONSTRAINT [FK_outlets_districts] FOREIGN KEY ([districtId]) REFERENCES [dbo].[districts] ([districtId]),
    CONSTRAINT [FK_outlets_outletTypes] FOREIGN KEY ([outletTypeId]) REFERENCES [dbo].[outletTypes] ([outletTypeId])
);


GO

