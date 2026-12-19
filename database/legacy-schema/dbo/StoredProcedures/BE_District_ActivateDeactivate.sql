






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_District_ActivateDeactivate]
@districtId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE districts SET districts.isActive = @isActive where districtId = @districtId  
END

GO

