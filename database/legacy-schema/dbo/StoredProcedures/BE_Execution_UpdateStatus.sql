






CREATE PROCEDURE [dbo].[BE_Execution_UpdateStatus]
(		
		@executionId bigInt,
      @statusId int
     
)
AS
	SET NOCOUNT OFF;
Update  executions
SET 
       [statusId] = @statusId,
	   [executionEndTime] = GETDATE()
	   

	  WHERE  executionId = @executionId


	  if (@statusId =22)
	   
	  Update  executions
	  Set 
	   [executionStartTime] = GETDATE()
	   

	  WHERE  executionId = @executionId
	  
	  if (@statusId =23)
	   
	  Update  executions
	  Set 
	   [executionEndTime] = GETDATE()
	   

	  WHERE  executionId = @executionId

GO

