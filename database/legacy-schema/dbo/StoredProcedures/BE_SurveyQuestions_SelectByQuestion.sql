






CREATE PROCEDURE [dbo].[BE_SurveyQuestions_SelectByQuestion]


@questionId bigint
--@provideCoolers bit

AS



	SET NOCOUNT ON;

	--IF @provideCoolers = 1
	BEGIN

	SELECT   Distinct     surveysQuestions.surveyId, surveysQuestions.questionId,surveysQuestions.isCoolerQuestion , surveysQuestions.questionOrder,'' as 'questionText'
FROM            surveysQuestions INNER JOIN
                         questions ON surveysQuestions.questionId = questions.questionId
						 WHERE surveysQuestions.questionId = @questionId


	END

GO

