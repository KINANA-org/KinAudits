


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Packs_SelectAll]
@packUseId	int,
@packTypeId	int
AS
BEGIN

SELECT        packs.packId, CAST(packs.packSize AS nvarchar) + ' ' + packSizeUnits.sizeUnitName AS UnitName, packs.packUseId, packs.packTypeId
FROM            packs INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId

WHERE        (packs.isActive = 1) AND
(@packUseId=-99 OR packUseId=@packUseId) AND
(@packTypeId=-99 OR packTypeId=@packTypeId)


END

GO

