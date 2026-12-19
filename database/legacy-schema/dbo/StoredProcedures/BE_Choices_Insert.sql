







CREATE PROCEDURE [dbo].[BE_Choices_Insert]
(
	@choiceName nvarchar(255),
	@choiceNameEn varchar(255),
	@order int,
	@choiceValue  int,
	@choiceListId int
)
AS
	SET NOCOUNT OFF;

	INSERT INTO [choices] (
	   [choiceText]
      ,[choiceTextEN]
      ,[choiceOrder]
      ,[choiceValue]
      ,[choiceListId]
	)

	 VALUES (@choiceName,@choiceNameEn,@order,@choiceValue,@choiceListId);

GO

