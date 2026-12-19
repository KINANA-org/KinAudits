



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Campaigns_SelectAll]
AS
BEGIN

SELECT       campaignId, campaignName, campaignNameEN, isActive
FROM            campaigns
Where isActive=1
order by campaignId desc
END

GO

