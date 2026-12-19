






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_District_SearchOutlet]

@cityId bigint =-1,
@regionId bigint =-1,
@districtId bigint =-1,
@outletTypeId bigint =-1,
@chainId bigint =-1

AS
BEGIN
	SET NOCOUNT ON;
SELECT DISTINCT districts.districtId, districts.districtName, cities.cityId, regions.regionId
FROM            outlets INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId

WHERE       (@districtId = - 1 OR outlets.districtId = @districtId) 
			AND (@cityId =-1 OR cities.cityId = @cityId)
			AND (@regionId =-1 OR regions.regionId = @regionId)
			AND (@outletTypeId =-1 OR outlets.outletTypeId = @outletTypeId)	
			AND (@chainId =-1 OR outlets.chainId = @chainId)	

	         AND outlets.isActive =1

END

GO

