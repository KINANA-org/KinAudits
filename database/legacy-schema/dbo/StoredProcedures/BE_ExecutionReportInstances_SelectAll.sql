






CREATE PROCEDURE [dbo].[BE_ExecutionReportInstances_SelectAll]
@executionId bigInt

AS
	SET NOCOUNT ON;
	Select ERI.*,RS.reportSetNameEN from executionReportsInstances  as ERI
	inner join reportSets as RS
	On RS.reportSetId = ERI.reportSetId
	WHERE executionId=@executionId

GO

