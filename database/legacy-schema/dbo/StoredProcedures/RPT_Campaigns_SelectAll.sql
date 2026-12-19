

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Campaigns_SelectAll]
@dealId		int
AS
BEGIN
SELECT        campaignId, campaignName, campaignNameEN, isActive
FROM            campaigns
WHERE        (dealId = @dealId) and isActive=1
END

GO

