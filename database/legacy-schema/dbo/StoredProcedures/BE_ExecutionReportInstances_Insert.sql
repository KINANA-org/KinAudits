






CREATE PROCEDURE [dbo].[BE_ExecutionReportInstances_Insert]
@executionId bigInt
      ,@reportSetId bigInt
      ,@exportFormatId bigInt
      ,@reportInstanceName nvarchar(255)
      ,@reportInstanceNameEN varchar(255)
      ,@reportOrder int
      ,@cityId bigInt
      ,@regionId bigInt
      ,@districtId bigInt
      ,@isPublished bit
      ,@isActive bit
      ,@remarks nvarchar(255)
AS
	SET NOCOUNT ON;
	Insert into executionReportsInstances(
	[executionId]
      ,[reportSetId]
      ,[exportFormatId]
      ,[reportInstanceName]
      ,[reportInstanceNameEN]
      ,[reportOrder]
      ,[cityId]
      ,[regionId]
      ,[districtId]
      ,[isPublished]
      ,[isActive]
      ,[remarks]
	
	)
	VAlues (
	@executionId 
      ,@reportSetId 
      ,@exportFormatId 
      ,@reportInstanceName 
      ,@reportInstanceNameEN 
      ,@reportOrder 
      ,@cityId 
      ,@regionId 
      ,@districtId 
      ,@isPublished 
      ,@isActive 
      ,@remarks 
	)

GO

