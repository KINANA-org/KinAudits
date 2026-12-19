






Create PROCEDURE [dbo].[BE_Product_SelectByID]

@productId bigint

AS
BEGIN
	SET NOCOUNT ON;
	SELECT        products.*, categories.classificationId, segments.industryId, brands.manufacturerId
FROM            products
				 
				 INNER JOIN
                         categories ON products.categoryId = categories.categoryId 
						 Inner JOIN classifications on classifications.classificationId = categories.classificationId
						 INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         brands ON products.brandId = brands.brandId
WHERE        (products.productId = @productId)

END

GO

