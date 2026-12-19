
CREATE PROCEDURE [dbo].[DeleteQuestion]
(
	@Original_questionId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [questions] WHERE (([questionId] = @Original_questionId))

GO

