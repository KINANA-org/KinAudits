






CREATE PROCEDURE [dbo].[BE_OutletSegment_Update]
(
	@outletId bigint,
	@segmentId bigint,
	@Original_outletId bigint,
	@Original_segmentId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [outletsSegments] SET [outletId] = @outletId, [segmentId] = @segmentId WHERE (([outletId] = @Original_outletId) AND ([segmentId] = @Original_segmentId));
	
SELECT outletId, segmentId FROM outletsSegments WHERE (outletId = @outletId) AND (segmentId = @segmentId)

GO

