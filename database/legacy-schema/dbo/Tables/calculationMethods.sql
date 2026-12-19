CREATE TABLE [dbo].[calculationMethods] (
    [calculationMethodId]     BIGINT         NOT NULL,
    [calculationMethodName]   NVARCHAR (255) NOT NULL,
    [calculationMethodNameEN] VARCHAR (255)  NULL,
    [isActive]                BIT            CONSTRAINT [DF_calculationMethods_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]                 NVARCHAR (255) NULL,
    CONSTRAINT [PK_calculationMethods] PRIMARY KEY CLUSTERED ([calculationMethodId] ASC)
);


GO

