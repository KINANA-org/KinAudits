






CREATE PROCEDURE [dbo].[BE_City_Update]
(
	@cityName nvarchar(50),
	@cityNameEN varchar(50),
	@isActive bit,
	@Original_cityId bigint,
	@cityId bigint
)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(c.cityId) from cities as C
	WHERE C.cityName = @cityName 
	and C.cityId != @Original_cityId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.cityId) from cities as C
	WHERE C.cityNameEN = @cityNameEN
	and C.cityId != @Original_cityId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [cities] SET [cityName] = @cityName, [cityNameEN] = @cityNameEN, [isActive] = @isActive WHERE (([cityId] = @Original_cityId));
	
SELECT cityId, cityName, cityNameEN, isActive FROM cities WHERE (cityId = @cityId)

GO

