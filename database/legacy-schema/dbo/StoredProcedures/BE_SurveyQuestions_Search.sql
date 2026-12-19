






CREATE PROCEDURE [dbo].[BE_SurveyQuestions_Search]


@surveyId bigint = -1
--@provideCoolers bit

AS



	SET NOCOUNT ON;

	--IF @provideCoolers = 1
	BEGIN

	SELECT        surveysQuestions.surveyId, surveysQuestions.questionId,surveysQuestions.isCoolerQuestion, questions.questionText , surveysQuestions.questionOrder
FROM            surveysQuestions INNER JOIN
                         questions ON surveysQuestions.questionId = questions.questionId	where surveyId = @surveyId OR surveyId = 2


	END
	--ELSE
	--SELECT        surveysQuestions.surveyId, surveysQuestions.questionId, questions.questionText
--FROM            surveysQuestions INNER JOIN
   --                      questions ON surveysQuestions.questionId = questions.questionId	where surveyId = @surveyId

GO

