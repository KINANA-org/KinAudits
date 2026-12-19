






CREATE PROCEDURE [dbo].[BE_CampaignsManufacturers_Delete]
@CampaignId bigInt,
@manufacturerId bigInt 
AS
	SET NOCOUNT ON;
	Begin Try
Delete       
FROM            campaignsManufacturers
WHERE campaignsManufacturers.campaignId = @CampaignId
and campaignsManufacturers.manufacturerId = @manufacturerId

	End Try
	Begin Catch 

	DELETE from campaignsManufacturersQuestions 
	WHERE campaignsManufacturersQuestions.campaignManufacturerId
	IN (
	SELECT CMQ.campaignManufacturerId from campaignsManufacturersQuestions as CMQ
	inner join campaignsManufacturers as CM 
	On CM.campaignManufacturerId = CMQ.campaignManufacturerId
	WHERE CM.campaignId =@CampaignId 
	and CM.manufacturerId=@manufacturerId)


	Delete       
	FROM            campaignsManufacturers
	WHERE campaignsManufacturers.campaignId = @CampaignId
	and campaignsManufacturers.manufacturerId = @manufacturerId

	End Catch

GO

