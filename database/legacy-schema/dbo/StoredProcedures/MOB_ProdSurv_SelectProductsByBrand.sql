-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ProdSurv_SelectProductsByBrand]
	-- Add the parameters for the stored procedure here
	@brandId bigint,
	@visitId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT    distinct    products.productId, products.productName, products.brandId,products.categoryId, categories.categoryName, packs.packSize, packSizeUnits.sizeUnitLetters, 
                         packTypes.packTypeName,categories.categoryName,packs.roundedSize
FROM            products INNER JOIN
                         categories ON products.categoryId = categories.categoryId INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId
						 inner join productsQuestions on productsQuestions.productId=products.productId
						 inner join campaignsProductsQuestions on productsQuestions.surveyQuestionId=campaignsProductsQuestions.surveyQuestionId
						 inner join campaignsProducts on campaignsProducts.productId=productsQuestions.productId  and campaignsProductsQuestions.campaignProductId=campaignsProducts.campaignProductId
						 inner join campaignsVisits on campaignsVisits.campaignId=campaignsProducts.campaignId

WHERE           (products.isActive = 'true') AND (products.brandId = @brandId) and campaignsVisits.visitId=@visitId

order by categories.categoryName , packs.roundedSize
END

GO

