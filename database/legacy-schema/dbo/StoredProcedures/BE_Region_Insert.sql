






CREATE PROCEDURE [dbo].[BE_Region_Insert]
(
	@regionName nvarchar(255),
	@regionNameEN varchar(255),
	@cityId bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;

	-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(R.regionId) from regions as R
	WHERE R.regionName = @regionName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(R.regionId) from regions as R
	WHERE R.regionNameEN = @regionNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else

INSERT INTO [regions] ([regionName], [regionNameEN], [cityId], [isActive]) VALUES (@regionName, @regionNameEN, @cityId, @isActive);
	
SELECT regionId, regionName, regionNameEN, cityId, isActive FROM regions WHERE (regionId = SCOPE_IDENTITY())

GO

