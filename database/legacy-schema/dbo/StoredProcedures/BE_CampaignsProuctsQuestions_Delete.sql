






Create PROCEDURE [dbo].[BE_CampaignsProuctsQuestions_Delete]
@campaignId bigInt,
@reportSetId bigINt
AS
	SET NOCOUNT ON;
DELETE from campaignsProductsQuestions 
WHERE campaignProductId IN (  
SELECT campaignProductId from campaignsProducts
WHERE campaignId =@campaignId
)
and campaignsProductsQuestions.reportSetId = @reportSetId

GO

