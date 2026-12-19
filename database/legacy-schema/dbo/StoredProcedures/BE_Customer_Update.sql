








 CREATE PROCEDURE [dbo].[BE_Customer_Update]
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
	@remarks nvarchar(255),
	@originalCustomerId int
)
AS
	SET NOCOUNT OFF;

	
	Update [customers]
	set [customerName]= @customerName,
	[customerNameEN] = @customerNameEN,
	[customerAddress] = @customerAddress,
	[customerTelNo] = @customerTelNo,
	[customerEmail] = @customerEmail,
	[customerFax] = @customerFax,
	[contactPerson]= @contactPerson,
	[contactTelNo] = @contactTelNo,
	[contactEmail] = @contactEmail,
	[logoImgPath]= @logoImgPath,
	[isActive] = @isActive,
	[remarks] = @remarks 
	where (([customerId] = @originalCustomerId))


	SELECT  customerId ,customerName ,  customerNameEN , ISNULL(customerAddress,'') 'customerAddress', ISNULL(customerTelNo,'') 'customerTelNo',ISNULL( customerEmail,'') 'customerEmail' , ISNULL(customerFax,'') 'customerFax', ISNULL(contactPerson,'') 'contactPerson', ISNULL(contactTelNo,'') 'contactTelNo', contactEmail , ISNULL(logoImgPath,'') 'logoImgPath',  isActive ,  ISNULL(remarks,'') 'remarks'  FROM customers WHERE ([customerId] = @originalCustomerId)

GO

