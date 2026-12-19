






Create PROCEDURE [dbo].[BE_CampaignsVisits_SelectbyVisitId]
@visitId bigINt
AS
	SET NOCOUNT ON;
	SELECT campaignsVisits.* , campaigns.campaignName from campaignsVisits
	Inner join campaigns on campaigns.campaignId = campaignsVisits.campaignId
	WHERE campaignsVisits.visitId = @visitId

GO

