







 CREATE PROCEDURE [dbo].[BE_CustomerUser_Update]
(
	@customerUserFullName nvarchar(255),
	@customerId bigint,
	@mobileNo1 nvarchar(255),
	@mobileNo2 nvarchar(255),
	@email nvarchar(255),
	@jobTitle nvarchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@originalCustomerUserId bigInt
)
AS
	SET NOCOUNT OFF;

	update customerUsers
	Set
	 customerUserFullName = @customerUserFullName,
	 customerId = @customerId,
	 mobileNo1 = @mobileNo1,
	 mobileNo2 = @mobileNo2,
	 email = @email,
	 jobTitle= @jobTitle,
	 isActive = @isActive,
	 remarks = @remarks
	  FROM customerUsers WHERE (customerUsers.customerUserId = @originalCustomerUserId)
	
	SELECT
	 [customerUserId]
      ,[customerUserFullName]
      ,[customerId]
      ,[mobileNo1]
      ,ISNULL([mobileNo2],'')'mobileNo2'
      ,[email]
      ,ISNULL([jobTitle],'')'jobTitle'
      ,[userSecId]
      ,[isActive]
      ,ISNULL([remarks],'')'remarks'
	 FROM customerUsers WHERE (customerUsers.customerUserId = @originalCustomerUserId)

GO

