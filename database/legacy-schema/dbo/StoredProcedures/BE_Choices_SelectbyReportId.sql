






CREATE PROCEDURE [dbo].[BE_Choices_SelectbyReportId]
@reportId int 
AS
	SET NOCOUNT ON;
SELECT      DISTINCT  choices.*
FROM            choices
Inner join choiceLists
On choiceLists.choiceListId = choices.choiceListId
Inner join questions 
on questions.choiceListId =choiceLists.choiceListId 
inner join reportsQuestions 
on questions.questionId = (
SELECT MAX(reportsQuestions.questionId) from reportsQuestions
WHERE reportsQuestions.reportId = @reportId
GROUP BY reportsQuestions.reportId
)
WHERE reportsQuestions.reportId = @reportId

GO

