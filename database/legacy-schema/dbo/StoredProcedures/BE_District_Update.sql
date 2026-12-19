






CREATE PROCEDURE [dbo].[BE_District_Update]
(
	@districtName nvarchar(255),
	@districtNameEN varchar(255),
	@regionId bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@districtId bigint
)
AS
	SET NOCOUNT OFF;

				-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(d.districtId) from districts as d
	WHERE d.districtName = @districtName
	and d.districtId != @districtId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(d.districtId) from districts as d
	WHERE d.districtNameEN = @districtNameEN
	and d.districtId != @districtId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [districts] SET [districtName] = @districtName, [districtNameEN] = @districtNameEN, [regionId] = @regionId, [isActive] = @isActive, [remarks] = @remarks WHERE (([districtId] = @districtId));
	
SELECT districtId, districtName, districtNameEN, regionId, isActive, remarks FROM districts WHERE (districtId = @districtId)

GO

