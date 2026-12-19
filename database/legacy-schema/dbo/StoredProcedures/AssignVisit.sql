





CREATE PROCEDURE [dbo].[AssignVisit]
(
	@visitId bigint,
	@AssignedemployeeId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [visits] SET [employeeId] = @AssignedemployeeId WHERE ((visitId = @visitId));

GO

