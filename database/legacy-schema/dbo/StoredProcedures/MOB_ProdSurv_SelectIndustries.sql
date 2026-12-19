-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ProdSurv_SelectIndustries]
	-- Add the parameters for the stored procedure here
 @visitId bigint	
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT DISTINCT  industries.industryId, industries.industryName
FROM            industries INNER JOIN
                         segments ON industries.industryId = segments.industryId INNER JOIN
						 classifications on classifications.segmentId=segments.segmentId inner join
                         categories ON classifications.classificationId = categories.classificationId INNER JOIN
                         products ON categories.categoryId = products.categoryId INNER JOIN
                         brands on brands.brandId=products.brandId 
						 ,productsQuestions 
							LEFT join campaignsProductsQuestions on productsQuestions.surveyQuestionId=campaignsProductsQuestions.surveyQuestionId
							LEFT join campaignsProducts on campaignsProducts.campaignProductId=campaignsProductsQuestions.campaignProductId
						 ,brandsQuestions 
							LEFT join campaignsBrandsQuestions on brandsQuestions.surveyQuestionId=campaignsBrandsQuestions.surveyQuestionId
							LEFT join campaignsBrands on campaignsBrands.campaignBrandId=campaignsBrandsQuestions.campaignBrandId
						 ,campaignsVisits

where industries.isActive=1 and campaignsVisits.visitId=@visitId	
and (campaignsProducts.productId=products.productId or campaignsBrands.brandId=brands.brandId)
		and (campaignsVisits.campaignId=campaignsProducts.campaignId or campaignsVisits.campaignId=campaignsBrands.campaignId)
END

GO

