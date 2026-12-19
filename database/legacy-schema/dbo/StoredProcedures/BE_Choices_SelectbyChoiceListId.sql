






CREATE PROCEDURE [dbo].[BE_Choices_SelectbyChoiceListId]
@choiceListId int
AS
	SET NOCOUNT ON;
SELECT        choices.*
FROM            choices
where    choices.choiceListId = @choiceListId
order by choices.choiceOrder ASC

GO

