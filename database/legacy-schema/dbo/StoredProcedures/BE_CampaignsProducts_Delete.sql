






CREATE PROCEDURE [dbo].[BE_CampaignsProducts_Delete]
@CampaignId bigInt,
@productId bigInt 
AS
	SET NOCOUNT ON;

	Begin Try
Delete       
FROM            campaignsProducts
WHERE campaignsProducts.campaignId = @CampaignId
and campaignsProducts.productId = @productId

	End Try
	Begin Catch 

	DELETE from campaignsproductsQuestions 
	WHERE campaignsproductsQuestions.campaignproductId
	IN (
	SELECT CBQ.campaignproductId from campaignsproductsQuestions as CBQ
	inner join campaignsproducts as CB 
	On CB.campaignproductId = CBQ.campaignproductId
	WHERE CB.campaignId =@CampaignId 
	and CB.productId=@productId)


	Delete       
	FROM            campaignsProducts
	WHERE campaignsProducts.campaignId = @CampaignId
	and campaignsProducts.productId = @productId
	End Catch

GO

