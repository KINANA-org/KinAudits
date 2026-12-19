







CREATE PROCEDURE [dbo].[BE_Choices_ReOrder]
(
	@choiceId BigInt,
	@Neworder int
)
AS
	SET NOCOUNT OFF;

	Update choices 
	Set 
      [choiceOrder] = @Neworder
	  where choices.choiceId = @choiceId;

GO

