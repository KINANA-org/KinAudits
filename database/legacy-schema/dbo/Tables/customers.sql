CREATE TABLE [dbo].[customers] (
    [customerId]      BIGINT         IDENTITY (1, 1) NOT NULL,
    [customerName]    NVARCHAR (255) NOT NULL,
    [customerNameEN]  VARCHAR (255)  NOT NULL,
    [customerAddress] NVARCHAR (255) NULL,
    [customerTelNo]   NVARCHAR (255) NULL,
    [customerEmail]   NVARCHAR (255) NULL,
    [customerFax]     NVARCHAR (255) NULL,
    [contactPerson]   NVARCHAR (255) NULL,
    [contactTelNo]    NVARCHAR (255) NULL,
    [contactEmail]    NVARCHAR (255) NULL,
    [logoImgPath]     NVARCHAR (255) NULL,
    [isActive]        BIT            CONSTRAINT [DF_customers_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]         NVARCHAR (255) NULL,
    CONSTRAINT [PK_customers] PRIMARY KEY CLUSTERED ([customerId] ASC)
);


GO

