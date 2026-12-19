






CREATE PROCEDURE [dbo].[BE_CampaignsBrands_Insert]
@CampaignId bigInt,
@BrandId bigInt
AS
	SET NOCOUNT ON;
	Begin Try
	Insert into campaignsBrands(campaignId,brandId)
	VAlues (@CampaignId,@BrandId) 
	End Try
	Begin Catch 
	End Catch

GO

