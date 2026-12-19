






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Pack_ActivateDeactivate]
@packId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE packs SET packs.isActive = @isActive where packId = @packId  
END

GO

