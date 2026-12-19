






CREATE PROCEDURE [dbo].[BE_PackSegment_Delete]
(
	@Original_segmentId bigint,
	@Original_packId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [packsSegments] WHERE (([segmentId] = @Original_segmentId) AND ([packId] = @Original_packId))

GO

