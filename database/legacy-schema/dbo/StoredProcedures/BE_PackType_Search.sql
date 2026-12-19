






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_PackType_Search] 

@packUseID bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
SELECT DISTINCT packTypes.packTypeId, packTypes.packTypeName, packTypes.isActive, packTypes.remarks, packTypes.packTypeNameEN
FROM            packs INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId
						 WHERE
						 (@packUseID =-1 OR packs.packUseId= @packUseID  )	
						 AND packs.isActive = 1				
End

GO

