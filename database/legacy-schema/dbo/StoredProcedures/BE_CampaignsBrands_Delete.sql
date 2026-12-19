






CREATE PROCEDURE [dbo].[BE_CampaignsBrands_Delete]
@CampaignId bigInt,
@brandId bigInt 
AS
	SET NOCOUNT ON;
	Begin Try
Delete       
FROM            campaignsBrands
WHERE campaignsBrands.campaignId = @CampaignId
and campaignsBrands.brandId = @brandId
	End Try
	Begin Catch 

	DELETE from campaignsBrandsQuestions 
	WHERE campaignsBrandsQuestions.campaignBrandId
	IN (
	SELECT CBQ.campaignBrandId from campaignsBrandsQuestions as CBQ
	inner join campaignsBrands as CB 
	On CB.campaignBrandId = CBQ.campaignBrandId
	WHERE CB.campaignId =@CampaignId 
	and CB.brandId=@brandId)


	Delete       
FROM            campaignsBrands
WHERE campaignsBrands.campaignId = @CampaignId
and campaignsBrands.brandId = @brandId

	End Catch

GO

