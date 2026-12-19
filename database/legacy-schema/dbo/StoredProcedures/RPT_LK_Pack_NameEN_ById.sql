



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Pack_NameEN_ById]
@packId			int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

SELECT        packs.packId, CAST(packs.packSize AS Varchar) + ' ' + packSizeUnits.sizeUnitNameEN + ' ' + packTypes.packTypeNameEN AS UnitName, packs.packUseId, packs.packTypeId
FROM            packs LEFT OUTER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId LEFT OUTER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId
WHERE        (packs.packId = @packId)
END

GO

