






Create PROCEDURE [dbo].[BE_ExecutionReportInstances_Delete]
@executionId bigInt

AS
	SET NOCOUNT ON;
	Delete  from executionReportsInstances 
	WHERE executionId=@executionId

GO

