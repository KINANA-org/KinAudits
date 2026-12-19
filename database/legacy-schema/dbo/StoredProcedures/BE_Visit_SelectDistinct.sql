






Create PROCEDURE [dbo].[BE_Visit_SelectDistinct]
AS
	SET NOCOUNT ON;
SELECT distinct    employeeId,scheduleId,outletId,MAX(visitFreqNo) numofvisit
FROM            visits
group by employeeId,scheduleId,outletId

GO

