






CREATE PROCEDURE [dbo].[BE_PackType_Update]
(
	@packTypeId bigint,
	@packTypeName nvarchar(255),
	@packTypeNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@Original_packTypeId bigint
)
AS
	SET NOCOUNT OFF;


	if   
	( SELECT COUNT(p.packTypeId) from packTypes as p
	WHERE p.packTypeName = @packTypeName
	and p.packTypeId != @packTypeId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(p.packTypeId) from packTypes as p
	WHERE p.packTypeNameEN = @packTypeNameEN
	and p.packTypeId != @packTypeId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [packTypes] SET  [packTypeName] = @packTypeName, [packTypeNameEN] = @packTypeNameEN, [isActive] = @isActive, [remarks] = @remarks WHERE (([packTypeId] = @Original_packTypeId));
	
SELECT packTypeId, packTypeName, packTypeNameEN, isActive, remarks FROM packTypes WHERE (packTypeId = @packTypeId)
Exec BE_Product_UpdateNames

GO

