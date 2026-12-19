


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Employees_Followup]
@campaignId			int,
@fromScheduleId		int,
@toScheduleId		int,
@employeeId			int
AS
BEGIN
SELECT DISTINCT VS.employeeId, VS.scheduleId, employees.employeeName,
                             (SELECT        COUNT(DISTINCT visits.visitId) AS Expr1
                                FROM            visits INNER JOIN
                                                         visitDetails ON visits.visitId = visitDetails.visitId
                                WHERE        (visitDetails.statusId = 3) AND (visits.scheduleId = VS.scheduleId) AND (visits.employeeId = VS.employeeId)) AS DoneVisitCount,
                             (SELECT        COUNT(DISTINCT visits_1.visitId) AS Expr1
                                FROM            visits AS visits_1 INNER JOIN
                                                         visitDetails AS visitDetails_2 ON visits_1.visitId = visitDetails_2.visitId
                                WHERE        (visitDetails_2.statusId <> 3) AND (visits_1.scheduleId = VS.scheduleId) AND (visits_1.employeeId = VS.employeeId)) AS NotDoneVisitCount
FROM            visits AS VS INNER JOIN
                         visitDetails AS visitDetails_1 ON VS.visitId = visitDetails_1.visitId INNER JOIN
                         employees ON VS.employeeId = employees.employeeId INNER JOIN
                         campaignsVisits ON VS.visitId = campaignsVisits.visitId
                        
--GROUP BY VS.employeeId, VS.scheduleId, employees.employeeName
Where        
                         (VS.scheduleId >= @fromScheduleId) AND (VS.scheduleId <= @toScheduleId) AND 
						 (@employeeId=-99 OR VS.employeeId = @employeeId)

END

GO

