
CREATE PROCEDURE [dbo].[BE_Product_UpdateNames]

AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	 --Upate English Names 
update p set productNameEN =  brands.brandNameEN+' - '+categories.categoryNameEN+' '+CAST(packs.packSize AS varchar(255))+'' +packSizeUnits.sizeUnitLettersEN+' ' +packTypes.packTypeNameEN 
FROM            products p inner join packs on packs.packId=p.packId inner join packSizeUnits   ON packSizeUnits.sizeUnitId = packs.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId inner JOIN
                         categories on categories.categoryId=p.categoryId inner JOIN
                         brands on brands.brandId=p.brandId inner join manufacturers on brands.manufacturerId=manufacturers.manufacturerId

--Upate Arabic Names 

update p set productName =  brands.brandName+' - '+categories.categoryName+' '+CAST(packs.packSize AS varchar(255))+'' +packSizeUnits.sizeUnitLetters+' ' +packTypes.packTypeName
FROM            products p inner join packs on packs.packId=p.packId inner join packSizeUnits   ON packSizeUnits.sizeUnitId = packs.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId inner JOIN
                         categories on categories.categoryId=p.categoryId inner JOIN
                         brands on brands.brandId=p.brandId inner join manufacturers on brands.manufacturerId=manufacturers.manufacturerId


  --Upate Product Alies

update p set productAlias =  brands.brandNameEN+' - '+CAST(packs.packSize AS varchar(255))+'' +packSizeUnits.sizeUnitLettersEN
FROM            products p inner join packs on packs.packId=p.packId inner join packSizeUnits   ON packSizeUnits.sizeUnitId = packs.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId inner JOIN
                         categories on categories.categoryId=p.categoryId inner JOIN
                         brands on brands.brandId=p.brandId inner join manufacturers on brands.manufacturerId=manufacturers.manufacturerId



END

GO

