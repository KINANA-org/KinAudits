







CREATE PROCEDURE [dbo].[BE_ChoiceList_SelectbyId]
(
@choiceListId bigINt
)
AS
	SET NOCOUNT OFF;


	 select [choiceListId]
      ,[choiceListName]
      ,[choiceListNameEN]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
	  from choiceLists 
	  where choiceLists.choiceListId = @choiceListId

GO

