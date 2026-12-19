






CREATE PROCEDURE [dbo].[BE_Manufacturer_Delete]
(
	@Original_manufacturerId bigint
)
AS
	SET NOCOUNT OFF;


DELETE FROM [manufacturers] WHERE (([manufacturerId] = @Original_manufacturerId))

GO

