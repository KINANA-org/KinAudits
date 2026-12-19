






Create PROCEDURE [dbo].[BE_Reports_Delete]
@reportId int

AS
DELETE from reports


WHERE reports.reportId = @reportId

GO

