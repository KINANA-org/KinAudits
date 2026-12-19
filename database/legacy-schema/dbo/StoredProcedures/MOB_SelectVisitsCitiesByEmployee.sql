
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectVisitsCitiesByEmployee]
	-- Add the parameters for the stored procedure here
	@employeeId bigint
	
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT DISTINCT cities.cityId, cities.cityName
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
WHERE        (visits.employeeId = @employeeId) AND (visitDetails.statusId <> 3) AND (visits.isActive = 1)
              AND schedules.monthNo=(SELECT MONTH(GETDATE())) 
			  AND schedules.year=(SELECT YEAR(GETDATE()))
END

GO

