






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
 CREATE Procedure [dbo].[BE_Outlet_SelectByID]

@outletId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        outlets.outletId, ISNULL(outlets.chainId,''), outlets.outletName, outlets.outletNameEN, outlets.outletAddress, outlets.outletTypeId, outlets.creatorUserId, outlets.outletTelNo, outlets.outletFax, outlets.contactPerson, 
                         outlets.contactTelNo, outlets.contactEmail, outlets.districtId, outlets.coord_Lat, outlets.coord_Long, outlets.grade, outlets.outletImagePath, outlets.isActive, outlets.remarks, cities.cityId, cities.cityName, 
                         regions.regionId, regions.regionName, districts.districtName
FROM            outlets INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId
WHERE        (outlets.outletId = @outletId)

END

GO

