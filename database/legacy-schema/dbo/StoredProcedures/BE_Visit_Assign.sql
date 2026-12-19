






CREATE PROCEDURE [dbo].[BE_Visit_Assign]
(
	@visitId bigint,
	@AssignedemployeeId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [visits] SET [employeeId] = @AssignedemployeeId WHERE ((visitId = @visitId));

GO

