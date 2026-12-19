






CREATE PROCEDURE [dbo].[BE_Employee_Delete]
(
	@Original_employeeId bigint
)
AS
	SET NOCOUNT OFF;



DELETE FROM [employees] WHERE (([employeeId] = @Original_employeeId))

GO

