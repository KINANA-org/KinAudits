






CREATE PROCEDURE [dbo].[BE_periods_Delete]
@periodId bigInt
AS
	SET NOCOUNT ON;

	DELETE from executions 
	WHERE fromPeriodId = @periodId OR toPeriodId = @periodId
DELETE from periods
WHERE periodId = @periodId

GO

