






Create PROCEDURE [dbo].[BE_Reports_Update]
(
	
	@reportName nvarchar(255),
	@reportNameEn varchar (255),
	@isActive bit,
	@remarks nvarchar(255),
	@reportId bigInt

)
AS
	SET NOCOUNT OFF;
Update  reports 
SET
       [reportName]= @reportName
      ,[reportNameEN]=@reportNameEn
      ,[isActive]=@isActive
      ,[remarks]=@remarks
	  WHERE reportId=@reportId

GO

