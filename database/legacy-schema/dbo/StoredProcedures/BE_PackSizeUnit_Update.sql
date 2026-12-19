






CREATE PROCEDURE [dbo].[BE_PackSizeUnit_Update]
(

	@sizeUnitId bigint,
	@sizeUnitName nvarchar(255),
	@sizeUnitNameEN varchar(255),
	@sizeUnitLetters nvarchar(5),
	@sizeUnitLettersEN varchar(5),
	@unitValue bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;
		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(PU.sizeUnitId) from packSizeUnits as PU
	WHERE PU.sizeUnitName = @sizeUnitName
	and PU.sizeUnitId != @sizeUnitId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(PU.sizeUnitId) from packSizeUnits as PU
	WHERE PU.sizeUnitNameEN = @sizeUnitNameEN
	and PU.sizeUnitId != @sizeUnitId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [packSizeUnits] SET [sizeUnitName] = @sizeUnitName, [sizeUnitNameEN] = @sizeUnitNameEN, [sizeUnitLetters] = @sizeUnitLetters, [sizeUnitLettersEN] = @sizeUnitLettersEN, [unitValue] = @unitValue,[isActive] = @isActive  WHERE (([sizeUnitId] = @sizeUnitId));
	
Exec BE_Product_UpdateNames

GO

