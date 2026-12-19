






CREATE PROCEDURE [dbo].[BE_Industry_Update]
(
	@industryName nvarchar(255),
	@industryNameEN varchar(255),
	@remarks nvarchar(255),
	@isActive bit,
	@Original_industryId bigint,
	@industryId bigint
)
AS
	SET NOCOUNT OFF-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(i.industryId) from industries as i
	WHERE i.industryName = @industryName
	and i.industryId !=@industryId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(i.industryId) from industries as i
	WHERE i.industryNameEN = @industryNameEN
	and i.industryId !=@industryId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

UPDATE [industries] SET [industryName] = @industryName, [industryNameEN] = @industryNameEN, [remarks] = @remarks,[isActive]=@isActive WHERE (([industryId] = @Original_industryId));

GO

