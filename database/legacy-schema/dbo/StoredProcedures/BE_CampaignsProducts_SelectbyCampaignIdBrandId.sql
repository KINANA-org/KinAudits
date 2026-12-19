






CREATE  PROCEDURE [dbo].[BE_CampaignsProducts_SelectbyCampaignIdBrandId]
@CampaignId bigInt,
@BrandId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaignsProducts.*,products.productName,products.productNameEN,p.packUseId , products.categoryId
FROM            campaignsProducts
inner join products on products.productId = campaignsProducts.productId
Inner JOIn packs as P
On Products.packId = P.packId
WHERE campaignsProducts.campaignId = @CampaignId
and products.brandId = @BrandId
order by P.packTypeId,P.roundedSize,P.packUseId

GO

