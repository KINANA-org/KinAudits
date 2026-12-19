






CREATE PROCEDURE [dbo].[BE_city_SelectByCampaignUser]
@CampaignId bigInt,
@userId bigInt


AS
	SET NOCOUNT ON;
SELECT        DISTINCT cities.*
FROM            campaignsDistricts
Inner join districts 
on districts.districtId = campaignsDistricts.districtId
Inner Join regions on regions.regionId = districts.regionId
Inner join cities on cities.cityId = regions.cityId
inner JOin campaigns as Cam On Cam.campaignId = campaignsDistricts.campaignId
inner join deals  as D on D.dealId = Cam.dealId
left JOin customers as C On C.customerId = D.customerId
left JOIN customerUsers as CU On CU.customerId = C.customerId
WHERE (campaignsDistricts.campaignId = @CampaignId OR @CampaignId  is Null)
and (CU.customerUserId = @userId OR @userId is Null)

GO

