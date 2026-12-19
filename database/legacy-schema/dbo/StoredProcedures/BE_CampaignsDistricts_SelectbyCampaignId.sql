






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_SelectbyCampaignId]
@CampaignId bigInt
AS
	SET NOCOUNT ON;
SELECT        campaignsDistricts.*,districtName
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
WHERE campaignsDistricts.campaignId = @CampaignId

GO

