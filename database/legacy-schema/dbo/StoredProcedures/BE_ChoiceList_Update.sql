







CREATE PROCEDURE [dbo].[BE_ChoiceList_Update]
(
	@choiceListName nvarchar(255),
	@choiceListNameEn varchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@choiceListId bigInt
)
AS
	SET NOCOUNT OFF;

	Update choiceLists 
	Set 
	
      [choiceListName] = @choiceListName
      ,[choiceListNameEN] = @choiceListNameEn
      ,[isActive] = @isActive
      ,[remarks] = @remarks
	  where choiceLists.choiceListId = @choiceListId;


	   select [choiceListId]
      ,[choiceListName]
      ,[choiceListNameEN]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
	  from choiceLists 
	  where choiceLists.choiceListId = @choiceListId;

GO

