






CREATE PROCEDURE [dbo].[BE_CampaignsBrands_SelectbyCampaignId]
@CampaignId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaignsBrands.* , brands.manufacturerId
FROM            campaignsBrands
inner Join brands on brands.brandId = campaignsBrands.brandId
WHERE campaignsBrands.campaignId = @CampaignId

GO

