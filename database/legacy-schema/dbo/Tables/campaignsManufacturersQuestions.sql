CREATE TABLE [dbo].[campaignsManufacturersQuestions] (
    [campaignManufacturerId] BIGINT NOT NULL,
    [surveyQuestionId]       BIGINT NOT NULL,
    [reportSetId]            BIGINT CONSTRAINT [DF_campaignsManufacturesQuestions_reportsCount] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_campaignsManufacturersQuestions] PRIMARY KEY CLUSTERED ([campaignManufacturerId] ASC, [surveyQuestionId] ASC, [reportSetId] ASC),
    CONSTRAINT [FK_campaignsManufacturersQuestions_campaignsManufacturers] FOREIGN KEY ([campaignManufacturerId]) REFERENCES [dbo].[campaignsManufacturers] ([campaignManufacturerId]),
    CONSTRAINT [FK_campaignsManufacturersQuestions_manufacturersQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[manufacturersQuestions] ([surveyQuestionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsManufacturersQuestions_reportSets] FOREIGN KEY ([reportSetId]) REFERENCES [dbo].[reportSets] ([reportSetId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

