






CREATE PROCEDURE [dbo].[BE_Industry_Insert]
(
	@industryName nvarchar(255),
	@industryNameEN varchar(255),
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(i.industryId) from industries as i
	WHERE i.industryName = @industryName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(i.industryId) from industries as i
	WHERE i.industryNameEN = @industryNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [industries] ([industryName], [industryNameEN], [remarks]) VALUES (@industryName, @industryNameEN, @remarks);
	
SELECT industryId, industryName, industryNameEN, remarks FROM industries WHERE (industryId = SCOPE_IDENTITY())

GO

