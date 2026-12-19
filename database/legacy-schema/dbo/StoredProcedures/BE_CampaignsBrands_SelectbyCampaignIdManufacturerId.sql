






CREATE  PROCEDURE [dbo].[BE_CampaignsBrands_SelectbyCampaignIdManufacturerId]
@CampaignId bigInt,
@manufacturerId bigInt,
@surveyId int

AS
	SET NOCOUNT ON;

	If (@surveyId = 4)
	(
	SELECT        campaignsBrands.*,brands.brandName,brands.brandNameEN
FROM            campaignsBrands
Inner join brands on brands.brandId = campaignsBrands.brandId
WHERE campaignsBrands.campaignId = @CampaignId
and brands.manufacturerId = @manufacturerId
AND campaignsBrands.brandId IN (
SELECT DISTINCT B.brandId
from campaignsProducts as CP
Inner JOIN products as P
On CP.productId = P.productId 
Inner join brands as B
On B.brandId = P.brandId
WHERE CP.campaignId = @CampaignId

)
	)
	Else If (@surveyId = 3)
	(
SELECT        campaignsBrands.*,brands.brandName,brands.brandNameEN
FROM            campaignsBrands
Inner join brands on brands.brandId = campaignsBrands.brandId
WHERE campaignsBrands.campaignId = @CampaignId
and brands.manufacturerId = @manufacturerId)

GO

