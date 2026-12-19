






Create PROCEDURE [dbo].[BE_ExecutionReportInstances_InsertPath]
@reportInstanceId bigInt
      ,@path varchar(MAX)

AS
	SET NOCOUNT ON;
	Update  executionReportsInstances
	Set reportInstancePath = @path
	WHERE reportInstanceId = @reportInstanceId

GO

