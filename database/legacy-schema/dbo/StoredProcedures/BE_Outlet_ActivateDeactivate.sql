






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Outlet_ActivateDeactivate]
@outletId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE outlets SET outlets.isActive = @isActive where outletId = @outletId  
END

GO

