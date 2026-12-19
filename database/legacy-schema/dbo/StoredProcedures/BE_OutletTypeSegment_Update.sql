






CREATE PROCEDURE [dbo].[BE_OutletTypeSegment_Update]
(
	@outletTypeId bigint,
	@segmentId bigint,
	@Original_outletTypeId bigint,
	@Original_segmentId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [outletTypesSegments] SET [outletTypeId] = @outletTypeId, [segmentId] = @segmentId WHERE (([outletTypeId] = @Original_outletTypeId) AND ([segmentId] = @Original_segmentId));
	
SELECT outletTypeId, segmentId FROM outletTypesSegments WHERE (outletTypeId = @outletTypeId) AND (segmentId = @segmentId)

GO

