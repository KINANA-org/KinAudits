






CREATE PROCEDURE [dbo].[BE_PackSegment_Update]
(
	@segmentId bigint,
	@packId bigint,
	@isActive bit,
	@Original_segmentId bigint,
	@Original_packId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [packsSegments] SET [segmentId] = @segmentId, [packId] = @packId, [isActive] = @isActive WHERE (([segmentId] = @Original_segmentId) AND ([packId] = @Original_packId));
	
SELECT segmentId, packId, isActive FROM packsSegments WHERE (packId = @packId) AND (segmentId = @segmentId)

GO

