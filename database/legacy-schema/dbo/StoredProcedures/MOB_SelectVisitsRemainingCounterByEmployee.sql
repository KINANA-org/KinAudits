
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectVisitsRemainingCounterByEmployee]
	-- Add the parameters for the stored procedure here
	@employeeId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        COUNT(visitDetails.visitId) AS remainingVisitsCount
FROM            visitDetails INNER JOIN
                         visitStatus ON visitDetails.statusId = visitStatus.statusId INNER JOIN
                         visits ON visitDetails.visitId = visits.visitId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
where      visits.employeeId=@employeeId and  visitDetails.statusId!=3 and visits.isActive='true'
              AND schedules.monthNo=(SELECT MONTH(GETDATE())) 
			  AND schedules.year=(SELECT YEAR(GETDATE()))

END

GO

