CREATE TABLE [dbo].[manufacturers] (
    [manufacturerId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [manufacturerName]   NVARCHAR (255) NOT NULL,
    [manufacturerNameEN] VARCHAR (255)  NOT NULL,
    [logoImgPath]        NVARCHAR (255) NULL,
    [isProvideCoolers]   BIT            CONSTRAINT [DF_manufacturers_provide_coolers] DEFAULT ((0)) NOT NULL,
    [isActive]           BIT            CONSTRAINT [DF_manufacturers_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]            NVARCHAR (255) NULL,
    CONSTRAINT [PK_manufacturers] PRIMARY KEY CLUSTERED ([manufacturerId] ASC)
);


GO

