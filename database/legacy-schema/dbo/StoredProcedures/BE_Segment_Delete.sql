






CREATE PROCEDURE [dbo].[BE_Segment_Delete]
(
	@Original_segmentId bigint
)
AS
	SET NOCOUNT OFF;


   DELETE FROM segments WHERE ((segmentId = @Original_segmentId))

GO

