






Create  PROCEDURE [dbo].[BE_ChoiceList_ActivateDeactivate]
@ChoiceListId bigInt,
@isActive bit
AS
	SET NOCOUNT OFF;


update choiceLists
set isActive = @isActive
where choiceLists.choiceListId = @ChoiceListId

GO

