CREATE TABLE [dbo].[reportSets] (
    [reportSetId]         BIGINT         IDENTITY (1, 1) NOT NULL,
    [surveyReportId]      BIGINT         NOT NULL,
    [campaignId]          BIGINT         NOT NULL,
    [reportSetName]       NVARCHAR (255) NOT NULL,
    [reportSetNameEN]     VARCHAR (255)  NOT NULL,
    [outletId]            BIGINT         NULL,
    [outletTypeId]        BIGINT         NULL,
    [chainId]             BIGINT         NULL,
    [industryId]          BIGINT         NULL,
    [segmentId]           BIGINT         NULL,
    [classificationId]    BIGINT         NULL,
    [categoryId]          BIGINT         NULL,
    [answer]              NVARCHAR (255) NULL,
    [calculationMethodId] BIGINT         NULL,
    [presentationFormId]  BIGINT         NULL,
    [packUseId]           BIGINT         NULL,
    [groupedBy]           BIGINT         NULL,
    [headerGroupedBy]     BIGINT         NULL,
    [surveyId]            BIGINT         NOT NULL,
    [isPublished]         BIT            CONSTRAINT [DF_reportSets_isPublished] DEFAULT ((1)) NOT NULL,
    [publishNotes]        NVARCHAR (MAX) NULL,
    [headerNotes]         NVARCHAR (255) NULL,
    [isActive]            BIT            CONSTRAINT [DF_reportSets_isActive] DEFAULT ((1)) NOT NULL,
    [remarks]             NVARCHAR (255) NULL,
    CONSTRAINT [PK_reportSets] PRIMARY KEY CLUSTERED ([reportSetId] ASC),
    CONSTRAINT [FK_reportSets_calculationMethods] FOREIGN KEY ([calculationMethodId]) REFERENCES [dbo].[calculationMethods] ([calculationMethodId]),
    CONSTRAINT [FK_reportSets_campaigns] FOREIGN KEY ([campaignId]) REFERENCES [dbo].[campaigns] ([campaignId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_reportSets_categories] FOREIGN KEY ([categoryId]) REFERENCES [dbo].[categories] ([categoryId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_chains] FOREIGN KEY ([chainId]) REFERENCES [dbo].[chains] ([chainId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_classifications] FOREIGN KEY ([classificationId]) REFERENCES [dbo].[classifications] ([classificationId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_industries] FOREIGN KEY ([industryId]) REFERENCES [dbo].[industries] ([industryId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_outlets] FOREIGN KEY ([outletId]) REFERENCES [dbo].[outlets] ([outletId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_outletTypes] FOREIGN KEY ([outletTypeId]) REFERENCES [dbo].[outletTypes] ([outletTypeId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_packUses] FOREIGN KEY ([packUseId]) REFERENCES [dbo].[packUses] ([packUseId]),
    CONSTRAINT [FK_reportSets_presentationForms] FOREIGN KEY ([presentationFormId]) REFERENCES [dbo].[presentationForms] ([presentationFormId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_segments] FOREIGN KEY ([segmentId]) REFERENCES [dbo].[segments] ([segmentId]) ON DELETE SET NULL ON UPDATE SET NULL,
    CONSTRAINT [FK_reportSets_surveys] FOREIGN KEY ([surveyId]) REFERENCES [dbo].[surveys] ([surveyId]),
    CONSTRAINT [FK_reportSets_surveysReports] FOREIGN KEY ([surveyReportId]) REFERENCES [dbo].[surveysReports] ([surveyReportId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO
ALTER TABLE [dbo].[reportSets] NOCHECK CONSTRAINT [FK_reportSets_chains];


GO

