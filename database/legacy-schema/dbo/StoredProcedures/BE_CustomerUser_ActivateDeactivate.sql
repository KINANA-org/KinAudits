







 Create PROCEDURE [dbo].[BE_CustomerUser_ActivateDeactivate]
(
	
	@customerUserId bigint,
	@isActive bit
	
)
AS
	Update  customerUsers 
	set isActive = @isActive
	where customerUserId = @customerUserId

GO

