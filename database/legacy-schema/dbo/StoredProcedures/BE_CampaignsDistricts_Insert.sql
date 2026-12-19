






CREATE PROCEDURE [dbo].[BE_CampaignsDistricts_Insert]
@CampaignId bigInt,
@districtId bigInt
AS
	SET NOCOUNT ON;
	Begin Try
	Insert into campaignsDistricts(campaignId,districtId)
	VAlues (@CampaignId,@districtId) 
	End Try
	Begin Catch 
	End Catch

GO

