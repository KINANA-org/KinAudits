
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectVisitsSummaryByOutletAndEmployee]
	-- Add the parameters for the stored procedure here
		@outletId bigint,
	@employeeId bigint

    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        visits.visitId, visits.employeeId, visits.scheduleId, visits.outletId, visits.visitFreqNo, visits.assignedDate, visits.isActive
FROM            visitDetails INNER JOIN
                         visits ON visitDetails.visitId = visits.visitId INNER JOIN
                         visitStatus ON visitDetails.statusId = visitStatus.statusId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
where      visits.employeeId=@employeeId and visits.isActive='true' and outletId=@outletId and visitDetails.statusId!=3 
              AND schedules.monthNo=(SELECT MONTH(GETDATE())) 
			  AND schedules.year=(SELECT YEAR(GETDATE()))

END

GO

