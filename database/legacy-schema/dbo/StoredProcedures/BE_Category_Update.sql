






CREATE PROCEDURE [dbo].[BE_Category_Update]
(
	@parentCategoryId bigint,
	@categoryName nvarchar(255),
	@categoryNameEN varchar(255),
	@categoryShortName nvarchar(30),
	@segmentId bigint,
	@classificationId bigINt,
	@remarks nvarchar(255),
	@Original_categoryId bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.categoryId) from categories as C
	WHERE C.categoryName = @categoryName
	and C.categoryId != @Original_categoryId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.categoryId) from categories as C
	WHERE C.categoryNameEN = @categoryNameEN
	and C.categoryId != @Original_categoryId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1
Else
	
	UPDATE [categories] SET [classificationId] = @classificationId, [categoryName] = @categoryName, [categoryNameEN] = @categoryNameEN, [categoryShortName] = @categoryShortName, [remarks] = @remarks, [isActive]= @isActive WHERE (([categoryId] = @Original_categoryId));
	Exec BE_Product_UpdateNames

GO

