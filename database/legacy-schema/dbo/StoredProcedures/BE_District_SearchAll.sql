






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_District_SearchAll] 

@regionId bigint = -1,
@districtName nvarchar(255) = Null
AS
BEGIN
	SET NOCOUNT ON;

SELECT        districts.districtId, districts.districtName, districts.districtNameEN, districts.regionId, districts.isActive, districts.remarks, cities.cityName, regions.regionName
FROM            districts INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId

		WHERE(@regionId =-1 OR districts.regionId = @regionId  )
      AND (@districtName IS NULL OR districtName LIKE '%' + @districtName + '%' OR @districtName IS NULL OR districtNameEN LIKE '%' + @districtName + '%')
	  
END

GO

