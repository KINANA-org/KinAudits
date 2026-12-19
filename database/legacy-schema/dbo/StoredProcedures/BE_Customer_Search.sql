







 CREATE PROCEDURE [dbo].[BE_Customer_Search]
  @searchText nvarchar(255) =null,
  @isActive bit
AS
	BEGIN
	SET NOCOUNT ON;
		SELECT  customerId, customerName ,  customerNameEN , ISNULL(customerAddress,'') 'customerAddress ', ISNULL(customerTelNo,'') 'customerTelNo',ISNULL( customerEmail,'') 'customerEmail' , ISNULL(customerFax,'') 'customerFax', ISNULL(contactPerson,'') 'contactPerson', ISNULL(contactTelNo,'') 'contactTelNo', contactEmail , ISNULL(logoImgPath,'') 'logoImgPath',  isActive ,  ISNULL(remarks,'') 'remarks'   FROM customers 
		where (customerName Like N'%'+@searchText+'%'
		or customerNameEN Like '%'+@searchText+'%'
		or contactPerson Like '%'+@searchText+'%')
		and isActive = @isActive



END

GO

