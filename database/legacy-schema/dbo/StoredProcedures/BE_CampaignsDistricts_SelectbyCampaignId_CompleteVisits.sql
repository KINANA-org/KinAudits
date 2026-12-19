






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectbyCampaignId_CompleteVisits]
@CampaignId bigInt,
@start dateTime,
@end dateTime
AS
	SET NOCOUNT ON;
SELECT      DISTINCT  campaignsDistricts.*,districtName
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner join campaignsVisits as CV
On CV.campaignDistrictId = campaignsDistricts.campaignDistrictId
Inner JOin visitDetails as VD
On VD.visitId = CV.visitId
WHERE campaignsDistricts.campaignId = @CampaignId
and VD.statusId = 3
and VD.endTime  >= @start
and VD.endTime <=@end

GO

