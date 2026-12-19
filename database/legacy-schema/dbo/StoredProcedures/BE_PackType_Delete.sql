






CREATE PROCEDURE [dbo].[BE_PackType_Delete]
(
	@Original_packTypeId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [packTypes] WHERE (([packTypeId] = @Original_packTypeId))

GO

