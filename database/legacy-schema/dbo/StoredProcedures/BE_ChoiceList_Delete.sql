







CREATE PROCEDURE [dbo].[BE_ChoiceList_Delete]
(

	@choiceListId bigInt
)
AS
	SET NOCOUNT OFF;

	DELETE from choiceLists 
	  where choiceLists.choiceListId = @choiceListId;

GO

