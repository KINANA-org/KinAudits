






CREATE PROCEDURE [dbo].[BE_CampaignsProducts_SelectbyReportSetId]
@reportSetId bigInt
AS
	SET NOCOUNT ON;
SELECT     DISTINCT  campaignsProducts.*,products.productName
FROM            campaignsProducts
			inner join products on products.productId = campaignsProducts.productId
			Inner join campaignsProductsQuestions
			On campaignsProductsQuestions.campaignProductId = campaignsProducts.campaignProductId
WHERE campaignsProductsQuestions.reportSetId = @reportSetId

GO

