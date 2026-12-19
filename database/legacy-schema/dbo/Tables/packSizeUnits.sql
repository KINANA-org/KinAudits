CREATE TABLE [dbo].[packSizeUnits] (
    [sizeUnitId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [sizeUnitName]      NVARCHAR (255) NOT NULL,
    [sizeUnitNameEN]    VARCHAR (255)  NOT NULL,
    [sizeUnitLetters]   NVARCHAR (5)   NOT NULL,
    [sizeUnitLettersEN] VARCHAR (5)    NOT NULL,
    [unitValue]         BIGINT         NOT NULL,
    [isActive]          BIT            CONSTRAINT [DF_packSizeUnits_isActive] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_packSizeUnits] PRIMARY KEY CLUSTERED ([sizeUnitId] ASC)
);


GO

