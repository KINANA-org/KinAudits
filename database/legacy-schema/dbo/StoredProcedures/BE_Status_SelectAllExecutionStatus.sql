






Create PROCEDURE [dbo].[BE_Status_SelectAllExecutionStatus]
AS
	SET NOCOUNT ON;
SELECT        statuses.*
FROM            statuses
where statuses.statusTypeId =2

GO

