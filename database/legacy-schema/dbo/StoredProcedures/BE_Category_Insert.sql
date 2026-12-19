






Create PROCEDURE [dbo].[BE_Category_Insert]
(
	@parentCategoryId bigint,
	@categoryName nvarchar(255),
	@categoryNameEN varchar(255),
	@categoryShortName nvarchar(30),
	@segmentId bigint,
	@classificationId bigINt,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.categoryId) from categories as C
	WHERE C.categoryName = @categoryName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.categoryId) from categories as C
	WHERE C.categoryNameEN = @categoryNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

	
	INSERT INTO [categories] ([classificationId], [categoryName], [categoryNameEN], [categoryShortName], [remarks]) VALUES (@classificationId, @categoryName, @categoryNameEN, @categoryShortName, @remarks);
	
	
	
SELECT categoryId, classificationId, categoryName, categoryNameEN, categoryShortName, remarks FROM categories WHERE (categoryId = SCOPE_IDENTITY())

GO

