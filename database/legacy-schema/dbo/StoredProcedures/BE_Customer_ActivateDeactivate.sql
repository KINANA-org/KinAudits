






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Customer_ActivateDeactivate]
@CustomerId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE customers SET customers.isActive = @isActive where customerId = @CustomerId  
END

GO

