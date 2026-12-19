CREATE TABLE [dbo].[settings] (
    [settingId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [settingName]   NVARCHAR (255) NULL,
    [settingNameEN] VARCHAR (255)  NULL,
    [settingKey]    NVARCHAR (255) NOT NULL,
    [settingValue]  NVARCHAR (255) NOT NULL,
    [isActive]      BIT            CONSTRAINT [DF_settings_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]       NVARCHAR (255) NULL,
    CONSTRAINT [PK_settings] PRIMARY KEY CLUSTERED ([settingId] ASC)
);


GO

