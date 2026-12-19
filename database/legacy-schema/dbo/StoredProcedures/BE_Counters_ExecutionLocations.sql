







CREATE PROCEDURE [dbo].[BE_Counters_ExecutionLocations]
@executionId bigInt,
@start datetime,
@end datetime
AS
	SET NOCOUNT OFF;


SELECT   DISTINCT     COUNT( Distinct cities.cityId) 'First' , COUNT(DISTINCT regions.regionId) 'Second' , COUNT (DISTINCT districts.districtId) 'Third' 
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner Join regions on regions.regionId = districts.regionId
Inner join cities on cities.cityId = regions.cityId
inner join executions as E 
On E.campaignId= campaignsDistricts.campaignId
Inner join campaignsVisits as CV
On CV.campaignDistrictId = campaignsDistricts.campaignDistrictId
Inner join visitDetails as VD
On VD.visitId = CV.visitId
WHERE executionId = @executionId
and VD.statusId=3
and VD.endTime between @start and @end

GO

