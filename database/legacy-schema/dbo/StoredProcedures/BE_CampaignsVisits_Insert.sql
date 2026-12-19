






Create PROCEDURE [dbo].[BE_CampaignsVisits_Insert]
@campaignId bigInt,
@visitId  bigInt
AS
	SET NOCOUNT ON;

If ( SELECT COUNT(CD.campaignDistrictId) from campaignsDistricts as CD
		inner join outlets as O
		On O.districtId = CD.districtId 
		Inner join visits as V
		On V.outletId = O.outletId
		WHERE V.visitId = @visitId
		and CD.campaignId = @campaignId ) = 0
	BEGIN	
		Insert into campaignsDistricts ([campaignId],[districtId])
		SELECT @campaignId, o.districtId
		from outlets as O
		Inner join visits as V
		On V.outletId = O.outletId
		WHERE V.visitId = @visitId
		
END

Insert into campaignsVisits([campaignId],[campaignDistrictId],[campaignVisitFreqNo],[visitId])
SELECT @campaignId,
CD.campaignDistrictId,
(SELECT COUNT(campaignsVisits.visitId) from campaignsVisits WHERE campaignsVisits.campaignId= @campaignId and campaignsVisits.visitId= @visitId)+1
,@visitId
from  campaignsDistricts as CD
inner join outlets as O
On O.districtId = CD.districtId
Inner join visits as V
On V.outletId = O.outletId
WHERE V.visitId = @visitId and CD.campaignId = @campaignId

GO

