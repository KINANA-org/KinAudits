-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ProdSurv_SelectQuestionsByProduct]
	-- Add the parameters for the stored procedure here
	@productId bigint,
	 @visitId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        distinct productsQuestions.questionId,productsQuestions.surveyQuestionId,surveysQuestions.questionOrder
FROM            productsQuestions INNER JOIN
                         surveysQuestions ON productsQuestions.questionId = surveysQuestions.questionId
						 		inner join campaignsProductsQuestions on productsQuestions.surveyQuestionId=campaignsProductsQuestions.surveyQuestionId
								inner join campaignsProducts on campaignsProducts.campaignProductId=campaignsProductsQuestions.campaignProductId
								inner join campaignsVisits  on campaignsVisits.campaignId=campaignsProducts.campaignId


WHERE        (productsQuestions.productId = @productId and surveysQuestions.surveyId=4) and productsQuestions.isActive=1
			and campaignsVisits.visitId=@visitId
ORDER BY surveysQuestions.questionOrder
END

GO

