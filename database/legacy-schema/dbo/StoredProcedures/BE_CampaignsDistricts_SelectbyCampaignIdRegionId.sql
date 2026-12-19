






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectbyCampaignIdRegionId]
@CampaignId bigInt,
@regionId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaignsDistricts.*, districtName, ISNULL(NULLIF(CAST(districts.districtNameEN as nvarchar),''), districts.districtName) as districtNameEN
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner Join regions on regions.regionId = districts.regionId
WHERE campaignsDistricts.campaignId = @CampaignId
AND		districts.regionId = @regionId

GO

