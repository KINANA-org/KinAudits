






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Manufacturer_SelectByCampaignId]

@campaignId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT Distinct I.*  FROM manufacturers as M 
	Inner JOIN Brands as B
	On B.manufacturerId = M.manufacturerId
	Inner JOIN products as P
	ON P.brandId = B.brandId
	Inner JOIN campaignsProducts as CP
	On CP.productId = P.productId
	Inner JOIN campaigns as C
	On C.campaignId = CP.campaignId 
	Inner JOIN segments as S
	On S.segmentId = B.segmentId 
	Inner JOIN industries as I
	ON I.industryId = S.industryId
	WHERE c.campaignId = @campaignId

END

GO

