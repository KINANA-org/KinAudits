
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectCoolersQuestionsByManufacturer]
	-- Add the parameters for the stored procedure here
	@manufacturerId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        coolersQuestions.questionId,coolersQuestions.surveyQuestionId
FROM            coolersQuestions INNER JOIN
                         surveysQuestions ON coolersQuestions.questionId = surveysQuestions.questionId
WHERE        (coolersQuestions.manufacturerId = @manufacturerId) and coolersQuestions.isActive=1
ORDER BY surveysQuestions.questionOrder
END

GO

