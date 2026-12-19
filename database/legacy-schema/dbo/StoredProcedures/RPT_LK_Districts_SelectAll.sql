


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Districts_SelectAll]
@campaignId				int,
@cityId					int,
@regionId					int
AS
BEGIN

SELECT DISTINCT districts.districtId, districts.districtName, ISNULL(NULLIF(CAST(districts.districtNameEN as nvarchar),''), districts.districtName) as districtNameEN
FROM            campaignsDistricts INNER JOIN
                         districts ON campaignsDistricts.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId
WHERE        (campaignsDistricts.campaignId = @campaignId) AND (districts.isActive = 1) AND (@regionId = - 99) OR
                         (campaignsDistricts.campaignId = @campaignId) AND (districts.isActive = 1) AND (districts.regionId = @regionId)
						 AND (@cityId=-99 OR regions.cityId=@cityId)
END

GO

