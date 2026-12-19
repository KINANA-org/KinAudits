CREATE TABLE [dbo].[segments] (
    [segmentId]       BIGINT         IDENTITY (1, 1) NOT NULL,
    [segmentName]     NVARCHAR (255) NOT NULL,
    [segmentNameEN]   VARCHAR (255)  NOT NULL,
    [industryId]      BIGINT         NOT NULL,
    [storedInCoolers] BIT            CONSTRAINT [DF_segments_stored_in_coolers] DEFAULT ((0)) NOT NULL,
    [isActive]        BIT            CONSTRAINT [DF_segments_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]         NVARCHAR (255) NULL,
    CONSTRAINT [PK_segments] PRIMARY KEY CLUSTERED ([segmentId] ASC),
    CONSTRAINT [FK_segments_industries] FOREIGN KEY ([industryId]) REFERENCES [dbo].[industries] ([industryId])
);


GO

