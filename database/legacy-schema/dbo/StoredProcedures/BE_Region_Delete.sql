






CREATE PROCEDURE [dbo].[BE_Region_Delete]
(
	@Original_regionId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [regions] WHERE (([regionId] = @Original_regionId))

GO

