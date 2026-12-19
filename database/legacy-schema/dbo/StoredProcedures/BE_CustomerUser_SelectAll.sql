







 CREATE PROCEDURE [dbo].[BE_CustomerUser_SelectAll]

AS
	SET NOCOUNT OFF;

	SELECT
	 [customerUserId]
      ,[customerUserFullName]
      ,customerUsers.[customerId]
      ,[mobileNo1]
      ,ISNULL([mobileNo2],'')'mobileNo2'
      ,customerUsers.[email]
      ,ISNULL([jobTitle],'')'jobTitle'
      ,[userSecId]
      ,customerUsers.[isActive]
      ,ISNULL(customerUsers.[remarks],'')'remarks'
	  , customers.customerName,
	  AspNetUsers.UserName 'userName'
	  From customerUsers
	  Inner JOin customers 
	  on customers.customerId = customerUsers.customerId
	  Inner JOIn AspNetUsers 
	  on customerUsers.userSecId = AspNetUsers.Id

GO

