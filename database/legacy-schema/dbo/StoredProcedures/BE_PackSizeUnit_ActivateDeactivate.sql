






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_PackSizeUnit_ActivateDeactivate]
@sizeUnitId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE packSizeUnits SET packSizeUnits.isActive = @isActive where packSizeUnits.sizeUnitId = @sizeUnitId  
END

GO

