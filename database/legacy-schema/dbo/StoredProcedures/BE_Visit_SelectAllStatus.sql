






CREATE PROCEDURE [dbo].[BE_Visit_SelectAllStatus]
AS
	SET NOCOUNT ON;
SELECT        statuses.*
FROM            statuses 
where statuses.statusTypeId =1

GO

