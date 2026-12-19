






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectCities]
@CampaignId bigInt

AS
	SET NOCOUNT ON;
SELECT        DISTINCT cities.cityId, cities.cityName,cities.cityNameEN
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner Join regions on regions.regionId = districts.regionId
Inner join cities on cities.cityId = regions.cityId
WHERE campaignsDistricts.campaignId = @CampaignId

GO

