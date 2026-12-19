CREATE TABLE [dbo].[districts] (
    [districtId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [districtName]   NVARCHAR (255) NOT NULL,
    [districtNameEN] VARCHAR (255)  NOT NULL,
    [regionId]       BIGINT         NOT NULL,
    [isActive]       BIT            CONSTRAINT [DF_districts_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_districts] PRIMARY KEY CLUSTERED ([districtId] ASC),
    CONSTRAINT [FK_districts_regions] FOREIGN KEY ([regionId]) REFERENCES [dbo].[regions] ([regionId])
);


GO

