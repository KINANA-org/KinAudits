
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_SelectProductsByBrand]
	-- Add the parameters for the stored procedure here
	@brandId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT        products.productId, products.productName, products.brandId,products.categoryId, categories.categoryName, packs.packSize, packSizeUnits.sizeUnitLetters, 
                         packTypes.packTypeName
FROM            products INNER JOIN
                         categories ON products.categoryId = categories.categoryId INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId
WHERE           (products.isActive = 'true') AND (products.brandId = @brandId)
order by categories.categoryName , packs.roundedSize
END

GO

