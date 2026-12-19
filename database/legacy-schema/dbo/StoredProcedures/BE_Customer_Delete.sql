






Create PROCEDURE [dbo].[BE_Customer_Delete]
(
	@Original_CustomerId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [customers] WHERE (([customerId] = @Original_CustomerId))

GO

