






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectRegionsByCityId]
@CampaignId bigInt,
@cityId bigInt
AS
	SET NOCOUNT ON;
SELECT        DISTINCT regions.regionId, regions.regionName,regions.regionNameEN
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId

Inner Join regions on regions.regionId = districts.regionId
Inner join cities on cities.cityId = regions.cityId
WHERE campaignsDistricts.campaignId = @CampaignId
AND		regions.cityId = @cityId

GO

