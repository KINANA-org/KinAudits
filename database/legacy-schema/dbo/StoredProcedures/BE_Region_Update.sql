






CREATE PROCEDURE [dbo].[BE_Region_Update]
(
	@regionName nvarchar(255),
	@regionNameEN varchar(255),
	@cityId bigint,
	@isActive bit,
	@Original_regionId bigint,
	@regionId bigint
)
AS
	SET NOCOUNT OFF;

		-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(R.regionId) from regions as R
	WHERE R.regionName = @regionName
	and R.regionId != @Original_regionId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(R.regionId) from regions as R
	WHERE R.regionNameEN = @regionNameEN
	and R.regionId != @Original_regionId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [regions] SET [regionName] = @regionName, [regionNameEN] = @regionNameEN, [cityId] = @cityId, [isActive] = @isActive WHERE (([regionId] = @Original_regionId));
	
SELECT regionId, regionName, regionNameEN, cityId, isActive FROM regions WHERE (regionId = @regionId)

GO

