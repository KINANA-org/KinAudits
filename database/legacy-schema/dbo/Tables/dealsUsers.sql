CREATE TABLE [dbo].[dealsUsers] (
    [dealId]    BIGINT         NOT NULL,
    [userSecId] NVARCHAR (128) NOT NULL,
    CONSTRAINT [PK_dealsUsers] PRIMARY KEY CLUSTERED ([dealId] ASC, [userSecId] ASC),
    CONSTRAINT [FK_dealsUsers_AspNetUsers] FOREIGN KEY ([userSecId]) REFERENCES [dbo].[AspNetUsers] ([Id]) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT [FK_dealsUsers_deals] FOREIGN KEY ([dealId]) REFERENCES [dbo].[deals] ([dealId]) ON DELETE CASCADE ON UPDATE CASCADE
);


GO

