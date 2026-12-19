






CREATE PROCEDURE [dbo].[BE_Product_SearchByBrandID]

@brandId bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
 
SELECT        products.productId, products.packId, products.categoryId, products.brandId, products.productName, products.productNameEN, products.isActive, products.remarks, categories.categoryName, 
                         segments.segmentName, industries.industryName, brands.brandName, industries.industryId, segments.segmentId, packUses.packUseName, packSizeUnits.sizeUnitName, packTypes.packTypeName, 
                         packs.packSize, manufacturers.manufacturerName, manufacturers.manufacturerId, categories.classificationId
FROM            products INNER JOIN
                         categories ON products.categoryId = categories.categoryId
						 Inner JOIN classifications on classifications.classificationId = categories.classificationId
						  INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         packUses ON packs.packUseId = packUses.packUseId INNER JOIN
                         manufacturers ON brands.manufacturerId = manufacturers.manufacturerId
						 WHERE
						@brandId =-1 OR products.brandId = @brandId
						 AND packs.isActive=1
						-- and products.isActive = 1

END

GO

