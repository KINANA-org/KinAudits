-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_Visits_SelectDistrictsByRegionAndEmployee]
	-- Add the parameters for the stored procedure here
	@regionId bigint,
	@employeeId bigint

    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT DISTINCT districts.districtId, districts.districtName, districts.regionId
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId  INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
where           dbo.visits.employeeId=@employeeId AND (visitDetails.statusId <> 3) 
				and districts.regionId= @regionId and visits.isActive=1
				AND schedules.monthNo=(SELECT MONTH(GETDATE())) 
			  AND schedules.year=(SELECT YEAR(GETDATE()))

END

GO

