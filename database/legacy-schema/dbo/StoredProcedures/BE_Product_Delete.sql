






CREATE PROCEDURE [dbo].[BE_Product_Delete]
(
	@Original_productId bigint
)
AS
	SET NOCOUNT OFF;

DELETE FROM [products] WHERE (([productId] = @Original_productId))

GO

