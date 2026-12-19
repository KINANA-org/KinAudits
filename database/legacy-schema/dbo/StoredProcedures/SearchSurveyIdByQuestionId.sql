
CREATE PROCEDURE [dbo].[SearchSurveyIdByQuestionId]


@questionId bigint = -1,
@output bigint output


AS



	SET NOCOUNT ON;

	
	IF exists (SELECT        surveysQuestions.surveyId, surveysQuestions.questionId, questions.questionText
FROM            surveysQuestions INNER JOIN
                         questions ON surveysQuestions.questionId = questions.questionId where surveysQuestions.questionId = @questionId)

						 begin
						set  @output = 1
						 End
						 else
						 set @output = -1

GO

