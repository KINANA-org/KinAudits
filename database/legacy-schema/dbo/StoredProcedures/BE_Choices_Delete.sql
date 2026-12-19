







CREATE PROCEDURE [dbo].[BE_Choices_Delete]
(
	@choiceId BigInt
)
AS
	SET NOCOUNT OFF;

	Delete from choices
	  where choices.choiceId = @choiceId;

GO

