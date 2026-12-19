






CREATE PROCEDURE [dbo].[BE_City_Insert]
(
	@cityName nvarchar(50),
	@cityNameEN varchar(50),
	@isActive bit
)
AS
	SET NOCOUNT OFF;

		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.cityId) from cities as C
	WHERE C.cityName = @cityName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.cityId) from cities as C
	WHERE C.cityNameEN = @cityNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else


INSERT INTO [cities] ([cityName], [cityNameEN], [isActive]) VALUES (@cityName, @cityNameEN, @isActive);
	
SELECT cityId, cityName, cityNameEN, isActive FROM cities WHERE (cityId = SCOPE_IDENTITY())

GO

