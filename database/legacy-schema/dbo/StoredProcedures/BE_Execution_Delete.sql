






CREATE PROCEDURE [dbo].[BE_Execution_Delete]
@executionId bigInt
AS
	SET NOCOUNT OFF;


DELETE  from executionReportsInstances 
WHERE executionId = @executionId

Delete executions
WHERE executionId = @executionId

GO

