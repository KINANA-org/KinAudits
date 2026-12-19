






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Segment_SelectByCampaignId]

@campaignId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT Distinct S.*,I.industryName  FROM  Brands as B
	Inner JOIN products as P
	ON P.brandId = B.brandId
	Inner JOIN campaignsProducts as CP
	On CP.productId = P.productId
	Inner JOIN campaigns as C
	On C.campaignId = CP.campaignId 
	Inner JOIN segments as S
	On S.segmentId = B.segmentId 
	inner join industries as I
	On I.industryId = S.industryId
	WHERE c.campaignId = @campaignId

END

GO

