






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Region_ActivateDeactivate]
@regionId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE regions SET regions.isActive = @isActive where regionId = @regionId  
END

GO

