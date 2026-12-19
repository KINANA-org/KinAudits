






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Manufacturer_ActivateDeactivate]
@manufacturerid bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE manufacturers SET manufacturers.isActive = @isActive where manufacturerId = @manufacturerid  
END

GO

