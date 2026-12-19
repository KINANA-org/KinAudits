






CREATE PROCEDURE [dbo].[BE_Manufacturer_Update]
(
	@manufacturerName nvarchar(255),
	@manufacturerNameEN varchar(255),
	@logoPath nvarchar(255),
	@isProvideCoolers bit,
	@isActive bit,
	@remarks nvarchar(255),
	@Original_manufacturerId bigint,
	@manufacturerId bigint
)
AS
	SET NOCOUNT OFF;
			-- Check Arabic Name Duplicates
if   
	( SELECT COUNT(m.manufacturerId) from manufacturers as m
	WHERE m.manufacturerName = @manufacturerName
	and m.manufacturerId != @manufacturerId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(m.manufacturerId) from manufacturers as m
	WHERE m.manufacturerNameEN = @manufacturerNameEN
		and m.manufacturerId != @manufacturerId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
UPDATE [manufacturers] SET [manufacturerName] = @manufacturerName, [manufacturerNameEN] = @manufacturerNameEN, [logoImgPath] = @logoPath, [isProvideCoolers] = @isProvideCoolers, [isActive] = @isActive, [remarks] = @remarks WHERE (([manufacturerId] = @Original_manufacturerId));
	
SELECT manufacturerId, manufacturerName, manufacturerNameEN, logoImgPath, isProvideCoolers, isActive, remarks FROM manufacturers WHERE (manufacturerId = @manufacturerId)

GO

