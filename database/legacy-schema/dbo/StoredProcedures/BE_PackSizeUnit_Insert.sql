






CREATE PROCEDURE [dbo].[BE_PackSizeUnit_Insert]
(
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
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(PU.sizeUnitId) from packSizeUnits as PU
	WHERE PU.sizeUnitNameEN = @sizeUnitNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [packSizeUnits] ([sizeUnitName], [sizeUnitNameEN], [sizeUnitLetters], [sizeUnitLettersEN], [unitValue],[isActive]) VALUES (@sizeUnitName, @sizeUnitNameEN, @sizeUnitLetters,@sizeUnitLettersEN,@unitValue,@isActive);

GO

