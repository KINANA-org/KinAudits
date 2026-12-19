







 Create PROCEDURE [dbo].[BE_CustomerUser_Search]
  @searchText nvarchar(255) = null,
  @customerId int,
  @isActive bit
AS
	BEGIN
	SET NOCOUNT ON;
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
		
		where ([customerName] Like '%'+@searchText+'%'
		or [customerUserFullName] Like '%'+@searchText+'%'
		or customers.customerName Like '%'+@searchText+'%')
		and (  @customerId IS null or customers.[customerId] = @customerId)
		and customerUsers.isActive = @isActive
End

GO

