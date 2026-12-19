







CREATE PROCEDURE [dbo].[BE_ChoiceList_Insert]
(
	@choiceListName nvarchar(255),
	@choiceListNameEn varchar(255),
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

	INSERT INTO [choiceLists] (
	   [choiceListName]
      ,[choiceListNameEN]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
	)

	 VALUES (@choiceListName,@choiceListNameEn,0,1,@remarks);
	 select [choiceListId]
      ,[choiceListName]
      ,[choiceListNameEN]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
	  FROM choiceLists
	WHERE choiceLists.choiceListId = SCOPE_IDENTITY()

GO

