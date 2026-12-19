






CREATE PROCEDURE [dbo].[BE_PackSizeUnit_Delete]
(
	@Original_packUnitId bigint
)
AS
	SET NOCOUNT OFF;


DELETE FROM packSizeUnits WHERE ((packSizeUnits.sizeUnitId = @Original_packUnitId))

GO

