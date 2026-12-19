






CREATE PROCEDURE [dbo].[BE_CampaignsManufacturers_Insert]
@CampaignId bigInt,
@manufacturerId bigInt
AS
	SET NOCOUNT ON;
	Begin Try
	Insert into campaignsManufacturers (campaignId,manufacturerId)
	VAlues (@CampaignId,@manufacturerId)
	End Try
	Begin Catch 
	End Catch

GO

