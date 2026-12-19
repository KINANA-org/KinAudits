






Create PROCEDURE [dbo].[BE_Questions_SelectAllbySurveyId]

@surveyId int
AS
	SET NOCOUNT ON;
SELECT        Q.*
FROM            questions as Q
inner join surveysQuestions as SQ
On SQ.questionId = Q.questionId
WHERE SQ.surveyId = @surveyId

GO

