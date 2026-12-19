-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ProdSurv_SelectBrandsQuestionsByBrand]
	-- Add the parameters for the stored procedure here
	 @brandId bigint,
	 @visitId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT   distinct brandsQuestions.questionId,brandsQuestions.surveyQuestionId,surveysQuestions.questionOrder
FROM            brandsQuestions 
				INNER JOIN surveysQuestions ON brandsQuestions.questionId = surveysQuestions.questionId
				inner join campaignsBrandsQuestions on brandsQuestions.surveyQuestionId=campaignsBrandsQuestions.surveyQuestionId
				inner join campaignsBrands on campaignsBrands.campaignBrandId=campaignsBrandsQuestions.campaignBrandId
				inner join campaignsVisits  on campaignsVisits.campaignId=campaignsBrands.campaignId


WHERE        (brandsQuestions.brandId = @brandId and surveysQuestions.surveyId=3) and brandsQuestions.isActive=1
				and campaignsVisits.visitId=@visitId	
ORDER BY surveysQuestions.questionOrder
END

GO

