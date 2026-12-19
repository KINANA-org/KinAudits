






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Visit_Search]

@employeeId bigint =-1,
@scheduleId bigint =-1,
@outletId bigint = -1,
@districtId bigint =-1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        visits.visitId, visits.employeeId, visits.scheduleId, visits.outletId, visits.visitFreqNo, visits.assignedDate, visits.isActive, outlets.outletName, outlets.districtId, districts.districtName, statuses.statusName, 
                         statuses.statusId
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                          statuses ON statuses.statusId = visitDetails.statusId and statuses.statusTypeId =1
	
WHERE       (@employeeId = - 1 OR visits.employeeId = @employeeId) 
			AND(@scheduleId = - 1 OR visits.scheduleId = @scheduleId) 
			AND(@outletId = - 1 OR visits.outletId = @outletId)
			AND(@districtId = - 1 OR outlets.districtId = @districtId)
			AND visits.isActive = 1
                      

END

GO

