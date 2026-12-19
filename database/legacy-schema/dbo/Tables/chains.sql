CREATE TABLE [dbo].[chains] (
    [chainId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [chainName]   NVARCHAR (255) NOT NULL,
    [chainNameEN] VARCHAR (255)  NOT NULL,
    [isActive]    BIT            CONSTRAINT [DF_chains_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]     NVARCHAR (255) NULL,
    CONSTRAINT [PK_chains] PRIMARY KEY CLUSTERED ([chainId] ASC)
);


GO

