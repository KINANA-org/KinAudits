






Create PROCEDURE [dbo].[BE_ExecutionReportInstances_SelectbyId]
@reportInstanceId bigInt

AS
	SET NOCOUNT ON;
	Select ERI.*,RS.reportSetNameEN from executionReportsInstances  as ERI
	inner join reportSets as RS
	On RS.reportSetId = ERI.reportSetId
	WHERE reportInstanceId=@reportInstanceId

GO

