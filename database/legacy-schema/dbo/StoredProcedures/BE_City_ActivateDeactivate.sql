






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_City_ActivateDeactivate]
@cityId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE cities SET cities.isActive = @isActive where cityId = @cityId  
END

GO

