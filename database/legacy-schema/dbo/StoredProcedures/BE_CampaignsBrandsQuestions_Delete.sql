






CREATE PROCEDURE [dbo].[BE_CampaignsBrandsQuestions_Delete]
@campaignId bigInt,
@reportSetId bigINt
AS
	SET NOCOUNT ON;
	Begin
DELETE from campaignsBrandsQuestions 
WHERE campaignBrandId IN (  
SELECT campaignBrandId from campaignsBrands
WHERE campaignId =@campaignId
)
and campaignsBrandsQuestions.reportSetId = @reportSetId


END

GO

