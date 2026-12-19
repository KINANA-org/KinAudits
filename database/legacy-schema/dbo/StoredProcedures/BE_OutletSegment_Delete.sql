






CREATE PROCEDURE [dbo].[BE_OutletSegment_Delete]
(
	@Original_outletId bigint,
	@Original_segmentId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [outletsSegments] WHERE (([outletId] = @Original_outletId) AND ([segmentId] = @Original_segmentId))

GO

