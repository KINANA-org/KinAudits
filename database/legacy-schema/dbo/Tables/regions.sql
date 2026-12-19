CREATE TABLE [dbo].[regions] (
    [regionId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [regionName]   NVARCHAR (255) NOT NULL,
    [regionNameEN] VARCHAR (255)  NOT NULL,
    [cityId]       BIGINT         NOT NULL,
    [isActive]     BIT            CONSTRAINT [DF_regions_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]      NVARCHAR (255) NULL,
    CONSTRAINT [PK_regions] PRIMARY KEY CLUSTERED ([regionId] ASC),
    CONSTRAINT [FK_regions_cities] FOREIGN KEY ([cityId]) REFERENCES [dbo].[cities] ([cityId])
);


GO

