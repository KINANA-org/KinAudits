CREATE TABLE [dbo].[classifications] (
    [classificationId]       BIGINT         IDENTITY (1, 1) NOT NULL,
    [classificationName]     NVARCHAR (255) NOT NULL,
    [classificationNameEN]   VARCHAR (255)  NOT NULL,
    [parentClassificationId] BIGINT         NULL,
    [segmentId]              BIGINT         NOT NULL,
    [isParentClassification] BIT            CONSTRAINT [DF_classifications_isParentClassification] DEFAULT ((0)) NULL,
    [isActive]               BIT            CONSTRAINT [DF_classifications_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]                NVARCHAR (255) NULL,
    CONSTRAINT [PK_classifications] PRIMARY KEY CLUSTERED ([classificationId] ASC),
    CONSTRAINT [FK_classifications_ParentClassification] FOREIGN KEY ([parentClassificationId]) REFERENCES [dbo].[classifications] ([classificationId]),
    CONSTRAINT [FK_classifications_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId])
);


GO

