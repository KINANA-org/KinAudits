CREATE TABLE [dbo].[campaignsBrandsQuestions] (
    [campaignBrandId]  BIGINT NOT NULL,
    [surveyQuestionId] BIGINT NOT NULL,
    [reportSetId]      BIGINT CONSTRAINT [DF_campaignsBrandsQuestions_reportSetId] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_campaignsBrandsQuestions] PRIMARY KEY CLUSTERED ([campaignBrandId] ASC, [surveyQuestionId] ASC, [reportSetId] ASC),
    CONSTRAINT [FK_campaignsBrandsQuestions_brandsQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[brandsQuestions] ([surveyQuestionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsBrandsQuestions_campaignsBrands] FOREIGN KEY ([campaignBrandId]) REFERENCES [dbo].[campaignsBrands] ([campaignBrandId]),
    CONSTRAINT [FK_campaignsBrandsQuestions_reportSets] FOREIGN KEY ([reportSetId]) REFERENCES [dbo].[reportSets] ([reportSetId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

