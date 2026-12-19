







 Create PROCEDURE [dbo].[BE_CustomerUser_Delete]
(
	
	@customerUserId bigint
	
)
AS
	Delete From customerUsers 
	where customerUserId = @customerUserId

GO

