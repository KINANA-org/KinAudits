






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Product_SearchPacks] 

@productId bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        products.packId, products.productId, packTypes.packTypeName, packs.packSize, packSizeUnits.sizeUnitName, packUses.packUseName
FROM            products INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         packUses ON packs.packUseId = packUses.packUseId
						 WHERE
						 (@productId =-1 OR products.productId = @productId)
						  and packs.isActive = 1
End

GO

