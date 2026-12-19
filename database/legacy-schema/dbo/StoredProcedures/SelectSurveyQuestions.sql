
CREATE PROCEDURE [dbo].[SelectSurveyQuestions]
AS
	SET NOCOUNT ON;
SELECT        surveysQuestions.*, questions.questionText
FROM            surveysQuestions INNER JOIN
                         questions ON surveysQuestions.questionId = questions.questionId

GO

