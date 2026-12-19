-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_LK_SelectQuestionsBySurvey]
	-- Add the parameters for the stored procedure here
	@surveyId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        questions.questionId,questions.questionShortText,questions.questionTypeId,ISNULL(questions.dependQuestionId,0), questionTypes.questionTypeNameEN
FROM            questions INNER JOIN
                         surveysQuestions ON questions.questionId = surveysQuestions.questionId INNER JOIN
                         surveys ON surveysQuestions.surveyId = surveys.surveyId INNER JOIN
                         questionTypes ON questions.questionTypeId = questionTypes.questionTypeId
where           surveys.surveyId=@surveyId  
order by surveysQuestions.questionOrder
END

GO

