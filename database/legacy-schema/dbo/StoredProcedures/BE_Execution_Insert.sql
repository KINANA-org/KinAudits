






Create PROCEDURE [dbo].[BE_Execution_Insert]
(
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
Insert into executions(
       [executionName]
      ,[executionNameEN]
      ,[campaignId]
      ,[fromPeriodId]
      ,[toPeriodId]
      ,[fromScheduleId]
      ,[toScheduleId]
      ,[fromDate]
      ,[toDate]
      ,[executionStartTime]
      ,[executionEndTime]
      ,[statusId]
      ,[intervalTypeId]
      ,[isAutomatic]
      ,[isPublished]
      ,[publishNotes]
      ,[headerNotes]
      ,[isActive]
      ,[remarks])

	  Values ( 
	  
	   @executionName 
      ,@executionNameEN 
      ,@campaignId 
      ,@fromPeriodId 
      ,@toPeriodId 
      ,@fromScheduleId 
      ,@toScheduleId 
      ,@fromDate 
      ,@toDate 
      ,@executionStartTime  
      ,@executionEndTime 
      ,@statusId 
      ,@intervalTypeId 
      ,@isAutomatic 
      ,@isPublished 
      ,@publishNotes
      ,@headerNotes 
      ,@isActive 
      ,@remarks 
	  )

GO

