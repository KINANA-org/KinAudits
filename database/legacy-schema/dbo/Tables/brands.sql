CREATE TABLE [dbo].[brands] (
    [brandId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [brandName]      NVARCHAR (255) NOT NULL,
    [brandNameEN]    VARCHAR (255)  NOT NULL,
    [manufacturerId] BIGINT         NOT NULL,
    [segmentId]      BIGINT         NULL,
    [isActive]       BIT            CONSTRAINT [DF_brands_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]        NVARCHAR (255) NULL,
    CONSTRAINT [PK_Table_1] PRIMARY KEY CLUSTERED ([brandId] ASC),
    CONSTRAINT [FK_brands_manufacturers] FOREIGN KEY ([manufacturerId]) REFERENCES [dbo].[manufacturers] ([manufacturerId]),
    CONSTRAINT [FK_brands_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId])
);


GO

