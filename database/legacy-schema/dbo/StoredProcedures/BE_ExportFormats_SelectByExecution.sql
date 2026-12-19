






Create PROCEDURE [dbo].[BE_ExportFormats_SelectByExecution]
@executionId bigInt
AS
	SET NOCOUNT ON;
SELECT     DisTINCT   EF.* 
FROM            exportFormats as EF
inner JOin executionReportsInstances as ERI
On ERI.exportFormatId = EF.exportFormatId

WHERE ERI.executionId= @executionId

GO

