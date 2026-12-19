







 Create PROCEDURE [dbo].[BE_CustomerUser_Insert]
(
	@customerUserFullName nvarchar(255),
	@customerId bigint,
	@mobileNo1 nvarchar(255),
	@mobileNo2 nvarchar(255),
	@email nvarchar(255),
	@jobTitle nvarchar(255),
	@userSecId nvarchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

	INSERT INTO [customerUsers] (
	   [customerUserFullName]
      ,[customerId]
      ,[mobileNo1]
      ,[mobileNo2]
      ,[email]
      ,[jobTitle]
      ,[userSecId]
      ,[isActive]
      ,[remarks])
	
	 VALUES (@customerUserFullName, @customerId,@mobileNo1 ,@mobileNo2,@email ,@jobTitle,@userSecId, @isActive, @remarks);
	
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
	 FROM customerUsers WHERE (customerId = SCOPE_IDENTITY())

GO

