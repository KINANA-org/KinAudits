






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectRegionsByCityId_CompleteVisits]
@CampaignId bigInt,
@cityId bigInt,
@start dateTime,
@end dateTime
AS
	SET NOCOUNT ON;
SELECT        DISTINCT regions.regionId, regions.regionName,regions.regionNameEN
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner join campaignsVisits as CV
On CV.campaignDistrictId = campaignsDistricts.campaignDistrictId
Inner JOin visitDetails as VD
On VD.visitId = CV.visitId
Inner Join regions on regions.regionId = districts.regionId
Inner join cities on cities.cityId = regions.cityId
WHERE campaignsDistricts.campaignId = @CampaignId
AND		regions.cityId = @cityId
and VD.statusId=3
and VD.endTime  >= @start
and VD.endTime <=@end

GO

