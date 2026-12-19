






CREATE PROCEDURE [dbo].[BE_Brand_Update]
(
	@brandName nvarchar(255),
	@brandNameEN varchar(255),
	@manufacturerId bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@segmentId bigint,
	@Original_brandId bigint,
	@brandId bigint
)
AS
	SET NOCOUNT OFF;
	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(b.brandId) from brands as b
	WHERE b.brandName= @brandName 
	and b.brandId != @brandId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(b.brandId) from brands as b
	WHERE b.brandNameEN= @brandNameEN 
	and b.brandId != @brandId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [brands] SET [brandName] = @brandName, [brandNameEN] = @brandNameEN, [manufacturerId] = @manufacturerId, [isActive] = @isActive, [remarks] = @remarks, [segmentId] = @segmentId WHERE (([brandId] = @Original_brandId));
	
SELECT brandId, brandName, brandNameEN, manufacturerId, isActive, remarks,segmentId FROM brands WHERE (brandId = @brandId)


Exec BE_Product_UpdateNames

GO

