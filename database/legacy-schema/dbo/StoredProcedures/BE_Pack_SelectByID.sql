






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Pack_SelectByID] 
	@packId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT        packSize, sizeUnitId, packUseId, packTypeId, roundedSize, isActive, remarks
FROM            packs where packId=@packId
END

GO

