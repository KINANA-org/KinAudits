CREATE TABLE [dbo].[cities] (
    [cityId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [cityName]   NVARCHAR (50)  NOT NULL,
    [cityNameEN] VARCHAR (50)   NOT NULL,
    [isActive]   BIT            CONSTRAINT [DF_cities_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]    NVARCHAR (255) NULL,
    CONSTRAINT [PK_cities] PRIMARY KEY CLUSTERED ([cityId] ASC)
);


GO

