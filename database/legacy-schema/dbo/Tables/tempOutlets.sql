CREATE TABLE [dbo].[tempOutlets] (
    [tempOutletId]      BIGINT         IDENTITY (1, 1) NOT NULL,
    [chainId]           BIGINT         NULL,
    [outletName]        NVARCHAR (255) NOT NULL,
    [outletNameEN]      VARCHAR (255)  NULL,
    [outletAddress]     NVARCHAR (255) NOT NULL,
    [outletTypeId]      BIGINT         NOT NULL,
    [creatorUserId]     NVARCHAR (128) NOT NULL,
    [outletTelNo]       NVARCHAR (255) NULL,
    [outletFax]         NVARCHAR (255) NULL,
    [contactPerson]     NVARCHAR (255) NULL,
    [contactTelNo]      NVARCHAR (255) NULL,
    [contactEmail]      NVARCHAR (255) NULL,
    [regionId]          BIGINT         NOT NULL,
    [districtId]        BIGINT         NULL,
    [otherDistrictName] NVARCHAR (255) NULL,
    [coord_X]           FLOAT (53)     NULL,
    [coord_Y]           FLOAT (53)     NULL,
    [grade]             NVARCHAR (20)  NULL,
    [outletImagePath]   NVARCHAR (255) NULL,
    [remarks]           NVARCHAR (255) NULL,
    CONSTRAINT [PK_tempOutlets] PRIMARY KEY CLUSTERED ([tempOutletId] ASC),
    CONSTRAINT [FK_tempOutlets_AspNetUsers] FOREIGN KEY ([creatorUserId]) REFERENCES [dbo].[AspNetUsers] ([Id]),
    CONSTRAINT [FK_tempOutlets_chains] FOREIGN KEY ([chainId]) REFERENCES [dbo].[chains] ([chainId]),
    CONSTRAINT [FK_tempOutlets_districts] FOREIGN KEY ([districtId]) REFERENCES [dbo].[districts] ([districtId]),
    CONSTRAINT [FK_tempOutlets_outletTypes] FOREIGN KEY ([outletTypeId]) REFERENCES [dbo].[outletTypes] ([outletTypeId]),
    CONSTRAINT [FK_tempOutlets_regions] FOREIGN KEY ([regionId]) REFERENCES [dbo].[regions] ([regionId])
);


GO

