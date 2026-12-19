






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Product_ActivateDeactivate] 
	@Original_productId bigint,
	@isActive bit
AS
BEGIN
	
	SET NOCOUNT ON;

	Update products SET isActive = @isActive 
	WHERE productId = @Original_productId
END

GO

