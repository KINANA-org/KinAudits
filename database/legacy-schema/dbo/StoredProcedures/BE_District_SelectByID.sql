






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_District_SelectByID]

@districtId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        cities.cityId, districts.*
FROM            districts INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId
WHERE        (districts.districtId = @districtId)

END

GO

