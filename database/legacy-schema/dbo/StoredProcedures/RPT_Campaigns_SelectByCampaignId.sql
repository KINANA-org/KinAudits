

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Campaigns_SelectByCampaignId]
@campaignId		int
AS
BEGIN
SELECT        campaignId, campaignName, campaignNameEN, isActive
FROM            campaigns
WHERE        (campaignId = @campaignId) and isActive=1
END

GO

