






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Brand_ActivateDeactivate]
@brandId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE brands SET brands.isActive = @isActive where brandId = @brandId  
END

GO

