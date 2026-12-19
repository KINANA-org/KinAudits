






CREATE PROCEDURE [dbo].[BE_PackType_Insert]
(
	@packTypeName nvarchar(255),
	@packTypeNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;


	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(p.packTypeId) from packTypes as p
	WHERE p.packTypeName = @packTypeName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(p.packTypeId) from packTypes as p
	WHERE p.packTypeNameEN = @packTypeNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [packTypes] ([packTypeName], [packTypeNameEN], [isActive], [remarks]) VALUES (@packTypeName, @packTypeNameEN, @isActive, @remarks);

GO

