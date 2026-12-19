






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_PackType_ActivateDeactivate]
@packTypeId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE packTypes SET packTypes.isActive = @isActive where packTypes.packTypeId = @packTypeId  
END

GO

