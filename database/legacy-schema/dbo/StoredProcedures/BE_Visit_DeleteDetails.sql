






CREATE PROCEDURE [dbo].[BE_Visit_DeleteDetails]
(
	@Original_visitId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [visitDetails] WHERE (([visitId] = @Original_visitId))

GO

