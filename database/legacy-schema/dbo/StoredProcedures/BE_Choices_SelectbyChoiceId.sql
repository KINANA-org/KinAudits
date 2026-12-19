






Create PROCEDURE [dbo].[BE_Choices_SelectbyChoiceId]
@choiceId int
AS
	SET NOCOUNT ON;
SELECT        choices.*
FROM            choices
where    choices.choiceId = @choiceId
order by choices.choiceOrder ASC

GO

