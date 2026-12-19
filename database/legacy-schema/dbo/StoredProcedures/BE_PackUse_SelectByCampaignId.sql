






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_PackUse_SelectByCampaignId]

@campaignId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT Distinct PT.*  FROM  packUses as PT
	inner Join packs as PK
	On PK.packUseId = PT.packUseId
	Inner JOIN products as P
	ON P.packId = PK.packId
	Inner JOIN campaignsProducts as CP
	On CP.productId = P.productId
	Inner JOIN campaigns as C
	On C.campaignId = CP.campaignId 
	WHERE c.campaignId = @campaignId

END

GO

