
CREATE PROCEDURE [dbo].[DeleteVisitStatus]
(
	@Original_statusId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [visitStatus] WHERE (([statusId] = @Original_statusId))

GO

