
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectProductsQuestionsByProduct]
	-- Add the parameters for the stored procedure here
	@productId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        productsQuestions.questionId,productsQuestions.surveyQuestionId
FROM            productsQuestions INNER JOIN
                         surveysQuestions ON productsQuestions.questionId = surveysQuestions.questionId
WHERE        (productsQuestions.productId = @productId and surveysQuestions.surveyId=4) and productsQuestions.isActive=1
ORDER BY surveysQuestions.questionOrder
END

GO

