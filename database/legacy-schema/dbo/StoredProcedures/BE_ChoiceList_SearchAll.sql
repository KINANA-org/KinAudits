







CREATE PROCEDURE [dbo].[BE_ChoiceList_SearchAll]
(
@searchText nvarchar(255)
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
	  where choiceLists.choiceListName Like '%'+@searchText+'%'
	  Or choiceLists.choiceListNameEN Like '%'+@searchText+'%'
	   order by choiceListId desc

GO

