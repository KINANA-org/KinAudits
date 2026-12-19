






Create PROCEDURE [dbo].[BE_Chain_Delete]
(
	@Original_chainId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [chains] WHERE (([chainId] = @Original_chainId))

GO

