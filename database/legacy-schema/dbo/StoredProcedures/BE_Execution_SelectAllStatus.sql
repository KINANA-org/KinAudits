






CREATE PROCEDURE [dbo].[BE_Execution_SelectAllStatus]
AS
	SET NOCOUNT ON;
SELECT        statuses.statusId, statuses.statusName
FROM            statuses
where statuses.statusTypeId =2

GO

