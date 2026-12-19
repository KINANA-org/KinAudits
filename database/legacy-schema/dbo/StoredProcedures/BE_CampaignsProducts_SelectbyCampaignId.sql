






CREATE PROCEDURE [dbo].[BE_CampaignsProducts_SelectbyCampaignId]
@CampaignId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaignsProducts.* , brands.brandId, brands.manufacturerId
FROM            campaignsProducts
Inner join products on products.productId = campaignsProducts.productId
inner Join brands on brands.brandId = Products.brandId
WHERE campaignsProducts.campaignId = @CampaignId

GO

