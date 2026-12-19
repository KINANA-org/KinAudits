







CREATE PROCEDURE [dbo].[BE_ChoiceList_Search]
(
@searchText nvarchar(255),
@isActive  bit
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
	  where (choiceLists.choiceListName Like '%'+@searchText+'%'
	  Or choiceLists.choiceListNameEN Like '%'+@searchText+'%')
	  and choiceLists.isActive = @isActive
	   order by choiceListId desc

GO

