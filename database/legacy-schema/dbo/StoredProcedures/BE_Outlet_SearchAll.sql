






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Outlet_SearchAll] 

@dateFrom Datetime = null,
@dateTo Datetime = null,
@outleTtypeID bigint = -1,
@chainId bigint = -1,
@cityId bigint = -1,
@regionId bigint = -1,
@districtId bigint = -1,
@outletName nvarchar(255) = Null,
--@isActive bit =1,
@RecordCount INT OUTPUT

AS
BEGIN
	SET NOCOUNT ON;
SELECT      outlets.outletId, ISNULL(outlets.chainId,''), outlets.outletName, outlets.outletNameEN, outlets.outletAddress, outlets.outletTypeId, outlets.creatorUserId, outlets.outletTelNo, outlets.outletFax, outlets.contactPerson, 
                         outlets.contactTelNo, outlets.contactEmail, outlets.districtId, outlets.coord_Lat, outlets.coord_Long, outlets.grade, outlets.outletImagePath, outlets.isActive, outlets.remarks, districts.districtName, regions.regionName, 
                         cities.cityName, outletTypes.outletTypeName , ISNULL(chains.chainName,''),outlets.creationDate
				
FROM            outlets INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId Inner JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId 
						 LEFT JOIN chains ON outlets.chainId = chains.chainId

						 WHERE(@outleTtypeID =-1 OR outlets.outletTypeId = @outleTtypeID  )
						AND (@chainId is NULL OR outlets.chainId = @chainId  )
						AND (@cityId =-1 OR cities.cityId = @cityId )
						AND (@regionId =-1 OR regions.regionId = @regionId )
						AND (@districtId = -1 OR outlets.districtId = @districtId )
      AND (@outletName IS NULL OR outlets.outletName LIKE '%' + @outletName + '%' OR @outletName IS NULL OR outlets.outletNameEN LIKE '%' + @outletName + '%')
	 -- AND (outlets.isActive = @isActive)
	  AND
	  ( (CAST(outlets.creationDate AS date) >= @dateFrom and CAST(outlets.creationDate AS date)<=@dateTo ) OR (CAST(outlets.creationDate AS date) >= @dateFrom and @dateTo is null) OR (CAST(outlets.creationDate AS date) <= @dateTo and @dateFrom is null) OR (@dateFrom is null and @dateTo is null) )
	
     

	 end

GO

