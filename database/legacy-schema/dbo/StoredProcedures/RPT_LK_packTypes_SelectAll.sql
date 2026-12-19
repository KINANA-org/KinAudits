


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_packTypes_SelectAll]
@packUseId		int
AS
BEGIN

SELECT DISTINCT packTypes.packTypeId, packTypes.packTypeName, packTypes.packTypeNameEN
FROM            packTypes INNER JOIN
                         packs ON packTypes.packTypeId = packs.packTypeId
WHERE        (packTypes.isActive = 1) AND (@packUseId = - 99) OR
                         (packTypes.isActive = 1) AND (packs.packUseId = @packUseId)
END

GO

