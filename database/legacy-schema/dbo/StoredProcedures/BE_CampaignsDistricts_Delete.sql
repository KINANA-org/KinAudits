






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_Delete]
@CampaignId bigInt,
@districtId bigInt 
AS
	SET NOCOUNT ON;
	Begin Try
Delete       
FROM            campaignsDistricts
WHERE campaignsDistricts.campaignId = @CampaignId
and campaignsDistricts.districtId = @districtId

	End Try
	Begin Catch 
	End Catch

GO

