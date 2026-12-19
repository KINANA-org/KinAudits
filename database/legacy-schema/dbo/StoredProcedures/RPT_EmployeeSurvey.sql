



CREATE PROCEDURE [dbo].[RPT_EmployeeSurvey] 

 @FromSchedule			int
,@ToSchedule			int
,@EmployeeID				int	=0

AS
BEGIN
	SET NOCOUNT ON;


SELECT     visits.employeeId, visits.scheduleId, visitDetails.statusId
FROM         visits INNER JOIN
                      visitDetails ON visits.visitId = visitDetails.visitId
WHERE     (visits.scheduleId >= @FromSchedule) AND (visits.scheduleId <= @ToSchedule) AND (visitDetails.statusId = 3) AND (@EmployeeID = -99) OR
                      (visits.scheduleId >= @FromSchedule) AND (visits.scheduleId <= @ToSchedule) AND (visitDetails.statusId = 3) AND (visits.employeeId = @EmployeeID)

END

GO

