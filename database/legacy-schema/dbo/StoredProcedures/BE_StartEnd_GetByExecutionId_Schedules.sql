



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_StartEnd_GetByExecutionId_Schedules]

@ExecutionId bigInt
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT 	CONCAT( CONCAT(S1.monthNo,'-'), S1.year) as 'fromDate',
 CONCAT( CONCAT(S2.monthNo,'-'), S2.year) as 'toDate'from executions as E
	inner join schedules as S1 On S1.ScheduleId =E.fromScheduleId
	inner JOin schedules as S2 On S2.scheduleId = E.toScheduleId 
	WHERE E.executionId= @executionId
END

GO

