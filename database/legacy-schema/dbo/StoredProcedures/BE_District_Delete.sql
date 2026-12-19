






CREATE PROCEDURE [dbo].[BE_District_Delete]
(
	@Original_districtId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [districts] WHERE (([districtId] = @Original_districtId))

GO

