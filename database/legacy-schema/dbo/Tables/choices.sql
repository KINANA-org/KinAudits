CREATE TABLE [dbo].[choices] (
    [choiceId]     BIGINT         IDENTITY (1, 1) NOT NULL,
    [choiceText]   NVARCHAR (255) NOT NULL,
    [choiceTextEN] VARCHAR (255)  NOT NULL,
    [choiceOrder]  BIGINT         NULL,
    [choiceValue]  NVARCHAR (255) NULL,
    [choiceListId] BIGINT         NOT NULL,
    CONSTRAINT [PK_choices] PRIMARY KEY CLUSTERED ([choiceId] ASC),
    CONSTRAINT [FK_choices_choiceLists] FOREIGN KEY ([choiceListId]) REFERENCES [dbo].[choiceLists] ([choiceListId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

