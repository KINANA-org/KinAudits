







CREATE PROCEDURE [dbo].[BE_Choices_Update]
(
	@choiceId bigINt,
	@choiceName nvarchar(255),
	@choiceNameEn varchar(255),
	@order int,
	@choiceValue  int
)
AS
	SET NOCOUNT OFF;

	Update choices 
	Set 
	
      [choiceText] = @choiceName
      ,[choiceTextEN] = @choiceNameEn
      ,[choiceOrder] = @order
      ,[choiceValue] = @choiceValue
	  where choices.choiceId = @choiceId;


	   
	   select 
	   [choiceId],
	   [choiceText]
      ,[choiceTextEN]
      ,[choiceOrder]
      ,[choiceValue]
      ,[choiceListId]
	  from choices 
	  where choices.choiceId = @choiceId;

GO

