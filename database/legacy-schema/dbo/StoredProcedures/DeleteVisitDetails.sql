
CREATE PROCEDURE [dbo].[DeleteVisitDetails]
(
	@Original_visitId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [visitDetails] WHERE (([visitId] = @Original_visitId))

GO

