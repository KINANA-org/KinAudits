






Create PROCEDURE [dbo].[BE_SurveyQuestions_Insert]
(
	@surveyId int,
	@QuestionId bigInt,
	@questionOrder int,
	@isCoolerQuestion bit

)
AS
	SET NOCOUNT OFF;
Insert Into surveysQuestions 
       ([surveyId],
	   [questionId]
      ,[questionOrder]
      ,[isCoolerQuestion])
values (
		@surveyId ,@QuestionId,@questionOrder,@isCoolerQuestion
)

GO

