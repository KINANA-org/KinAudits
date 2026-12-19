






CREATE PROCEDURE [dbo].[BE_OutletTypeSegment_Delete]
(
	@Original_outletTypeId bigint,
	@Original_segmentId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [outletTypesSegments] WHERE (([outletTypeId] = @Original_outletTypeId) AND ([segmentId] = @Original_segmentId))

GO

