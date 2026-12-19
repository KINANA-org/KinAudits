






CREATE PROCEDURE [dbo].[BE_Product_Update]
(
	@packId bigint,
	@categoryId bigint,
	@brandId bigint,
	@productName nvarchar(255),
	@productNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@Original_productId bigint,
	@productId bigint
)
AS
	SET NOCOUNT OFF;


	if   
	( SELECT COUNT(P.productId) from products as P
	WHERE p.productName = @productName
	and p.productId != @productId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates

Else
UPDATE [products] SET [packId] = @packId, [categoryId] = @categoryId, [brandId] = @brandId, [productName] = @productName,

 [productNameEN] = (SELECT b.brandNameEN + ' ' + C.categoryNameEN + ' '  +CAST(P.packSize as nvarchar) + ' '+ PSU.sizeUnitLettersEN+ ' '+ PT.packTypeNameEN  from   brands as b
	 inner join categories as C
	 On C.categoryId = @categoryId
	 Inner join packs as p on p.packId = @packId 
	 inner join packSizeUnits PSU on PSU.sizeUnitId = P.sizeUnitId 
	 Inner join packTypes as PT On PT.packTypeId = P.packTypeId
	 WHERE P.packId=@packId
	 and b.brandId = @brandId
	 and C.categoryId = @categoryId
						 )
 , [isActive] = @isActive, [remarks] = @remarks WHERE (([productId] = @Original_productId));
	
SELECT productId, packId, categoryId, brandId, productName, productNameEN, isActive, remarks FROM products WHERE (productId = @productId)

GO

