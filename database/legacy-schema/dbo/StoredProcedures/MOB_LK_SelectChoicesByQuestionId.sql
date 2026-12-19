


CREATE PROCEDURE [dbo].[MOB_LK_SelectChoicesByQuestionId]
@questionId bigint
AS
	SET NOCOUNT ON;
SELECT        choices.choiceId,choices.choiceText,choices.choiceOrder,choices.choiceTextEN
FROM            choices inner join choiceLists on choices.choiceListId=choiceLists.choiceListId inner join questions on questions.choiceListId=choiceLists.choiceListId
where    questions.questionId=@questionId
order by choices.choiceOrder ASC

GO

