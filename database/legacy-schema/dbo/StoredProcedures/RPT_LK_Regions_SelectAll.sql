


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Regions_SelectAll]
@campaignId				int,
@cityId					int
AS
BEGIN

SELECT DISTINCT regions.regionId, regions.regionName, regions.regionNameEN, regions.isActive
FROM            campaignsDistricts INNER JOIN
                         districts ON campaignsDistricts.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId
WHERE        
(regions.isActive = 1) AND (campaignsDistricts.campaignId = @campaignId) AND (@cityId=-99 or regions.cityId = @cityId)
END

GO

