
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectManufacturersQuestionsByManufacturer]
	-- Add the parameters for the stored procedure here
	@manufacturerId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        manufacturersQuestions.questionId,manufacturersQuestions.surveyQuestionId
FROM            manufacturersQuestions INNER JOIN
                         surveysQuestions ON manufacturersQuestions.questionId = surveysQuestions.questionId
WHERE        (manufacturersQuestions.manufacturerId = @manufacturerId and surveysQuestions.surveyId=1) and manufacturersQuestions.isActive=1
ORDER BY surveysQuestions.questionOrder
END

GO

