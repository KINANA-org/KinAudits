







CREATE PROCEDURE [dbo].[BE_Product_API_Insert]
(
	@packId bigint,
	@categoryId bigint,
	@brandId bigint,
	@productName nvarchar(255),
	@productNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
--BEGIN TRY

Declare @productID bigint
Declare @questionID bigint

INSERT INTO [products] ([packId], [categoryId], [brandId], [productName], [productNameEN], [isActive], [remarks])
 VALUES 

(@packId,
 @categoryId,
  @brandId,
   @productName, 
	(SELECT b.brandNameEN + ' ' + C.categoryNameEN + ' '  +CAST(P.packSize as nvarchar) + ' '+ PSU.sizeUnitLettersEN+ ' '+ PT.packTypeNameEn  from   brands as b
	 inner join categories as C
	 On C.categoryId = @categoryId
	 Inner join packs as p on p.packId = @packId 
	 inner join packSizeUnits PSU on PSU.sizeUnitId = P.sizeUnitId 
	 Inner join packTypes as PT On PT.packTypeId = P.packTypeId
	 WHERE P.packId=@packId
	 and b.brandId = @brandId
	 and C.categoryId = @categoryId
						 )
	 , @isActive,
	   @remarks);


Set @productID = SCOPE_IDENTITY()	

DECLARE product_cursor CURSOR FOR 
SELECT questionId
FROM surveysQuestions
WHERE surveyId = 4

OPEN product_cursor

FETCH NEXT FROM product_cursor 
INTO @questionID

WHILE @@FETCH_STATUS = 0
 BEGIN

        INSERT INTO [productsQuestions] ([productId], [questionId]) VALUES (@productID, @questionID)
        FETCH NEXT FROM product_cursor INTO @questionID
  END

CLOSE product_cursor
DEALLOCATE product_cursor


SELECT @productID 'ProductId'

--SELECT  productId, packId, categoryId, brandId, productName, productNameEN, isActive, remarks FROM products WHERE (productId = @productID)

--END TRY	
--	BEGIN CATCH	
--SELECT productId, packId, categoryId, brandId, productName, productNameEN, isActive, remarks FROM products WHERE (productId = SCOPE_IDENTITY())
--END CATCH;

GO

