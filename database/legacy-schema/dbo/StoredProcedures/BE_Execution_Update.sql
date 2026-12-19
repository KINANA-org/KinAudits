






Create PROCEDURE [dbo].[BE_Execution_Update]
(		
		@executionId bigInt,
	   @executionName nvarchar(255)
      ,@executionNameEN varchar(255)
      ,@campaignId BigInt
      ,@fromPeriodId BigInt
      ,@toPeriodId BigInt
      ,@fromScheduleId int
      ,@toScheduleId int
      ,@fromDate date
      ,@toDate date
      ,@executionStartTime datetime 
      ,@executionEndTime datetime
      ,@statusId int
      ,@intervalTypeId int
      ,@isAutomatic bit
      ,@isPublished bit
      ,@publishNotes nvarchar(255)
      ,@headerNotes nvarchar(255)
      ,@isActive bit
      ,@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
Update  executions
SET 
       [executionName] = @executionName
      ,[executionNameEN] = @executionNameEN
      ,[campaignId]  = @campaignId
      ,[fromPeriodId] =@fromPeriodId
      ,[toPeriodId] = @toPeriodId
      ,[fromScheduleId] = @fromScheduleId
      ,[toScheduleId] = @toScheduleId
      ,[fromDate] = @fromDate
      ,[toDate] = @toDate
      ,[executionStartTime] = @executionStartTime
      ,[executionEndTime] =@executionEndTime
      ,[statusId] = @statusId
      ,[intervalTypeId] = @intervalTypeId
      ,[isAutomatic] = @isAutomatic
      ,[isPublished] = @isPublished
      ,[publishNotes] = @publishNotes
      ,[headerNotes] = @headerNotes
      ,[isActive] = @isActive 
      ,[remarks] = @remarks

	  WHERE  executionId = @executionId

GO

