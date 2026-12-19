






CREATE PROCEDURE [dbo].[BE_CampaignsManufacturers_SelectbyCampaignId]
@CampaignId bigInt,
@surveyId int
AS
	SET NOCOUNT ON;

	 
	IF ( @surveyId = 1)
	(
SELECT        campaignsManufacturers.*,manufacturers.manufacturerName,manufacturerNameEN
FROM            campaignsManufacturers
			inner join manufacturers on manufacturers.manufacturerId = campaignsManufacturers.manufacturerId
WHERE campaignsManufacturers.campaignId = @CampaignId
)
Else If (@surveyId = 3)
	(
SELECT        campaignsManufacturers.*,manufacturers.manufacturerName,manufacturerNameEN
FROM            campaignsManufacturers
			inner join manufacturers on manufacturers.manufacturerId = campaignsManufacturers.manufacturerId
WHERE campaignsManufacturers.manufacturerId In (
SELECT Distinct B.manufacturerId 
from campaignsBrands as CB
Inner JOIN brands as B
On B.brandId = CB.brandId
and CB.campaignId  = @CampaignId
)
and campaignsManufacturers.campaignId = @CampaignId

)
Else If (@surveyId = 4 )
	(
SELECT        campaignsManufacturers.*,manufacturers.manufacturerName,manufacturerNameEN
FROM            campaignsManufacturers
			inner join manufacturers on manufacturers.manufacturerId = campaignsManufacturers.manufacturerId
WHERE campaignsManufacturers.campaignId = @CampaignId
and campaignsManufacturers.manufacturerId IN (
SELECT Distinct B.manufacturerId 
from campaignsProducts as CP
Inner JOIN products as P
On P.productId = CP.productId
Inner JOIN brands as B
On B.brandId = P.brandId
and CP.campaignId = @CampaignId
)
)

GO

