






CREATE PROCEDURE [dbo].[BE_Pack_Delete]
(
	@Original_packId bigint
)
AS
	SET NOCOUNT OFF;


DELETE FROM [packs] WHERE (([packId] = @Original_packId))

GO

