






CREATE PROCEDURE [dbo].[BE_Reports_Insert]
(
	
	@reportName nvarchar(255),
	@reportNameEn varchar (255),
	@reportTypeId int,
	@isAppRecord bit,
	@isDefault bit,
	@isActive bit,
	@remarks nvarchar(255)

)
AS
	SET NOCOUNT OFF;
Insert Into reports 
       ([reportName]
      ,[reportNameEN]
      ,[reportTypeId]
      ,[isAppRecord]
	  ,[isDefault]
      ,[isActive]
      ,[remarks])
values (
		@reportName,
		@reportNameEn,
		@reportTypeId
      ,@isAppRecord
	  ,@isDefault
      ,@isActive
      ,@remarks
) 


SELECT reports.* From reports where reports.reportId = SCOPE_IDENTITY();

GO

