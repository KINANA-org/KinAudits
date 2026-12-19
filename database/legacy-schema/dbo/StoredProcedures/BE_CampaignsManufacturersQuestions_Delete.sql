






CREATE PROCEDURE [dbo].[BE_CampaignsManufacturersQuestions_Delete]
@campaignId bigInt,
@reportSetId bigINt
AS
	SET NOCOUNT ON;
DELETE from campaignsManufacturersQuestions 
WHERE campaignManufacturerId IN (  
SELECT campaignManufacturerId from campaignsManufacturers
WHERE campaignId =@campaignId
)
and campaignsManufacturersQuestions.reportSetId = @reportSetId

GO

