






CREATE PROCEDURE [dbo].[BE_District_Insert]
(
	@districtName nvarchar(255),
	@districtNameEN varchar(255),
	@regionId bigint,
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(d.districtId) from districts as d
	WHERE d.districtName = @districtName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(d.districtId) from districts as d
	WHERE d.districtNameEN = @districtNameEN
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
INSERT INTO [districts] ([districtName], [districtNameEN], [regionId], [isActive], [remarks]) VALUES (@districtName, @districtNameEN, @regionId, @isActive, @remarks);
	
SELECT districtId, districtName, districtNameEN, regionId, isActive, remarks FROM districts WHERE (districtId = SCOPE_IDENTITY())

GO

