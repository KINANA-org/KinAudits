
CREATE PROCEDURE [dbo].[DeleteChoice]
(
	@Original_choiceId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [choices] WHERE (([choiceId] = @Original_choiceId))

GO

