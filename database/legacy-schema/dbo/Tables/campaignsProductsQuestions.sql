CREATE TABLE [dbo].[campaignsProductsQuestions] (
    [campaignProductId] BIGINT NOT NULL,
    [surveyQuestionId]  BIGINT NOT NULL,
    [reportSetId]       BIGINT CONSTRAINT [DF_campaignsProductsQuestions_reportSetId] DEFAULT ((1)) NOT NULL,
    CONSTRAINT [PK_campaignsProductsQuestions_1] PRIMARY KEY CLUSTERED ([campaignProductId] ASC, [surveyQuestionId] ASC, [reportSetId] ASC),
    CONSTRAINT [FK_campaignsProductsQuestions_campaignsProducts] FOREIGN KEY ([campaignProductId]) REFERENCES [dbo].[campaignsProducts] ([campaignProductId]),
    CONSTRAINT [FK_campaignsProductsQuestions_productsQuestions] FOREIGN KEY ([surveyQuestionId]) REFERENCES [dbo].[productsQuestions] ([surveyQuestionId]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_campaignsProductsQuestions_reportSets] FOREIGN KEY ([reportSetId]) REFERENCES [dbo].[reportSets] ([reportSetId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

