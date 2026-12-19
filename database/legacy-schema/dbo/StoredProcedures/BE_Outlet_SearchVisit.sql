






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Outlet_SearchVisit] 

@schedualID bigint,
@outleTtypeID bigint = -1,
@chainId bigint = -1,
@cityId bigint = -1,
@regionId bigint = -1,
@districtId bigint = -1,
@outletName nvarchar(255) = Null

AS
BEGIN
	SET NOCOUNT ON;
SELECT    distinct    outlets.outletId,  CASE WHEN visits.visitId IS NULL THEN N'غير مخصص' ELSE N'مخصص' END AS hasVisit ,outlets.chainId, outlets.outletName, outlets.outletNameEN, outlets.outletAddress, outlets.outletTypeId, outlets.creatorUserId, outlets.outletTelNo, outlets.outletFax, outlets.contactPerson, 
                         outlets.contactTelNo, outlets.contactEmail, outlets.districtId, outlets.coord_Lat, outlets.coord_Long, outlets.grade, outlets.outletImagePath, outlets.isActive, outlets.remarks, districts.districtName, regions.regionName, 
                         cities.cityName, outletTypes.outletTypeName, chains.chainName
FROM            outlets INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId LEFT JOIN
                         chains ON outlets.chainId = chains.chainId LEFT OUTER JOIN
                         visits ON outlets.outletId = visits.outletId and visits.scheduleId = @schedualID

						 WHERE(@outleTtypeID =-1 OR outlets.outletTypeId = @outleTtypeID  )
						AND (@chainId is NULL OR outlets.chainId = @chainId  )
						AND (@cityId =-1 OR cities.cityId = @cityId )
						AND (@regionId =-1 OR regions.regionId = @regionId )
						AND (@districtId =-1 OR outlets.districtId = @districtId )
      AND (@outletName IS NULL OR outlets.outletName LIKE '%' + @outletName + '%' OR @outletName IS NULL OR outlets.outletNameEN LIKE '%' + @outletName + '%')
End

GO

