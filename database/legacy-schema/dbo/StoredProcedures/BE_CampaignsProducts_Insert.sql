






CREATE PROCEDURE [dbo].[BE_CampaignsProducts_Insert]
@CampaignId bigInt,
@ProductId bigInt
AS
	SET NOCOUNT ON;
	Begin Try
	Insert into campaignsProducts(campaignId,productId)
	VAlues (@CampaignId,@ProductId) 
		End Try
	Begin Catch 
	End Catch
		

		
		Begin try 
		Insert into campaignsBrands 
		SELECT @CampaignId, B.brandId 
		from products as P
		inner JOIN brands as B
		On P.brandId =  B.brandId
		WHERE P.productId = @ProductId
		End try

		Begin Catch
		END catch

GO

