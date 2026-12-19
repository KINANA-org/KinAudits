CREATE TABLE [dbo].[parametersTemplates] (
    [reportTemplateId]     BIGINT NOT NULL,
    [parameterId]          BIGINT NOT NULL,
    [isRequiredParameter]  BIT    NOT NULL,
    [reportParameterOrder] BIGINT NULL,
    CONSTRAINT [PK_parametersTemplates] PRIMARY KEY CLUSTERED ([reportTemplateId] ASC, [parameterId] ASC),
    CONSTRAINT [FK_parametersTemplates_parameters] FOREIGN KEY ([parameterId]) REFERENCES [dbo].[parameters] ([parameterId]),
    CONSTRAINT [FK_parametersTemplates_reportTemplates] FOREIGN KEY ([reportTemplateId]) REFERENCES [dbo].[reportTemplates] ([reportTemplateId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

