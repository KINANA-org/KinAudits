






CREATE PROCEDURE [dbo].[BE_Pack_SelectAll]
AS
	SET NOCOUNT ON;

SELECT        packs.*, packSizeUnits.sizeUnitName, packUses.packUseName, packTypes.packTypeName
FROM            packs INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         packUses ON packs.packUseId = packUses.packUseId

GO

