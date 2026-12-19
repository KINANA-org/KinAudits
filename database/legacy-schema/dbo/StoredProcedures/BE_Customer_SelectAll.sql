







 CREATE PROCEDURE [dbo].[BE_Customer_SelectAll]

AS
	SET NOCOUNT OFF;

		SELECT  customerId, customerName ,  customerNameEN , ISNULL(customerAddress,'') 'customerAddress ', ISNULL(customerTelNo,'') 'customerTelNo',ISNULL( customerEmail,'') 'customerEmail' , ISNULL(customerFax,'') 'customerFax', ISNULL(contactPerson,'') 'contactPerson', ISNULL(contactTelNo,'') 'contactTelNo', contactEmail , ISNULL(logoImgPath,'') 'logoImgPath',  isActive ,  ISNULL(remarks,'') 'remarks'   FROM customers

GO

