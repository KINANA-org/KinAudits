







CREATE PROCEDURE [dbo].[BE_ChoiceList_SelectAll]

AS
	SET NOCOUNT OFF;


	 select [choiceListId]
      ,[choiceListName]
      ,[choiceListNameEN]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
	  from choiceLists 
	  order by choiceListId desc

GO

