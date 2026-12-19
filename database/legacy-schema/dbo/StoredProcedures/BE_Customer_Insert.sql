







 CREATE PROCEDURE [dbo].[BE_Customer_Insert]
(
	@customerName nvarchar(255),
	@customerNameEN varchar(255),
	@customerAddress nvarchar(255),
	@customerTelNo nvarchar(255),
	@customerEmail nvarchar(255),
	@customerFax nvarchar(255),
	@contactPerson nvarchar(255),
	@contactTelNo nvarchar(255),
	@contactEmail nvarchar(255),
	@logoImgPath nvarchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

	INSERT INTO [customers] ([customerName], [customerNameEN],[customerAddress],[customerTelNo],[customerEmail],[customerFax],[contactPerson],[contactTelNo],[contactEmail],[logoImgPath], [isActive], [remarks])
	
	 VALUES (@customerName, @customerNameEN,@customerAddress,@customerTelNo,@customerEmail,@customerFax,@contactPerson,@contactTelNo,@contactEmail,@logoImgPath, @isActive, @remarks);
	
	SELECT  customerName ,  customerNameEN , ISNULL(customerAddress,'') 'customerAddress ', ISNULL(customerTelNo,'') 'customerTelNo',ISNULL( customerEmail,'') 'customerEmail' , ISNULL(customerFax,'') 'customerFax', ISNULL(contactPerson,'') 'contactPerson', ISNULL(contactTelNo,'') 'contactTelNo', contactEmail , ISNULL(logoImgPath,'') 'logoImgPath',  isActive ,  ISNULL(remarks,'') 'remarks'  FROM customers WHERE (customerId = SCOPE_IDENTITY())

GO

