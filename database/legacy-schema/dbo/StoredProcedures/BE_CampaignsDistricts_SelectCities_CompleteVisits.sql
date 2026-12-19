






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectCities_CompleteVisits]
@CampaignId bigInt,
@start dateTime,
@end dateTime

AS
	SET NOCOUNT ON;
SELECT        DISTINCT cities.cityId, cities.cityName,cities.cityNameEN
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
and VD.statusId = 3
and VD.endTime  >= @start
and VD.endTime <=@end

GO

