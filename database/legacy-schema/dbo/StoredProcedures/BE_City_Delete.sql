






CREATE PROCEDURE [dbo].[BE_City_Delete]
(
	@Original_cityId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [cities] WHERE (([cityId] = @Original_cityId))

GO

