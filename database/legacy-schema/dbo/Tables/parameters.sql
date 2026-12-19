CREATE TABLE [dbo].[parameters] (
    [parameterId]          BIGINT         NOT NULL,
    [parameterKey]         NVARCHAR (255) NOT NULL,
    [parameterName]        NVARCHAR (255) NOT NULL,
    [parameterNameEN]      VARCHAR (255)  NOT NULL,
    [isLookupParameter]    BIT            CONSTRAINT [DF_parameters_isLookupParameter] DEFAULT ((0)) NOT NULL,
    [IsMultipartParameter] BIT            CONSTRAINT [DF_parameters_IsMultipartParameter] DEFAULT ((0)) NOT NULL,
    [isActive]             BIT            CONSTRAINT [DF_parameters_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]              NVARCHAR (255) NULL,
    CONSTRAINT [PK_parameters] PRIMARY KEY CLUSTERED ([parameterId] ASC)
);


GO

