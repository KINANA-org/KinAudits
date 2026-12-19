






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Region_SearchAll] 

@cityId bigint = -1,
@regionName nvarchar(255) = Null--,
--@isActive bit  = 1

AS
BEGIN
	SET NOCOUNT ON;

SELECT        regions.regionId, regions.regionName, regions.regionNameEN, regions.cityId, regions.isActive, cities.cityName
FROM            regions INNER JOIN
                         cities ON regions.cityId = cities.cityId

						 WHERE(@cityId =-1 OR regions.cityId = @cityId  )
      AND (@regionName IS NULL OR regionName LIKE '%' + @regionName + '%' OR @regionName IS NULL OR regionNameEN LIKE '%' + @regionName + '%')
	--  AND (regions.isActive = @isActive)

END

GO

