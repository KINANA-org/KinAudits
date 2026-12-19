


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Cities_SelectAll]
@campaignId				int
AS
BEGIN

SELECT DISTINCT cities.cityId, cities.cityName, cities.cityNameEN
FROM            campaignsDistricts INNER JOIN
                         districts ON campaignsDistricts.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId
WHERE        (cities.isActive = 1) AND (campaignsDistricts.campaignId = @campaignId)
END

GO

