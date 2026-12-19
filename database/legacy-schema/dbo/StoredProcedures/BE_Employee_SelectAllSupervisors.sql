






CREATE PROCEDURE [dbo].[BE_Employee_SelectAllSupervisors]
AS
	SET NOCOUNT ON;
SELECT        employees.*
FROM            employees where supervisorId = -1

GO

