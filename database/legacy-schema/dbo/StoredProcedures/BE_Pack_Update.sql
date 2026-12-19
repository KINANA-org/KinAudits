






CREATE PROCEDURE [dbo].[BE_Pack_Update]
(
	@packSize float,
	@sizeUnitId bigint,
	@packUseId bigint,
	@packTypeId bigint,
	@roundedSize float,
	@remarks nvarchar(255),
	@Original_packId bigint,
	@packId bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;
UPDATE [packs] SET [packSize] = @packSize, [sizeUnitId] = @sizeUnitId, [packUseId] = @packUseId, [packTypeId] = @packTypeId, [roundedSize] = @roundedSize,[isActive] = @isActive ,[remarks] = @remarks WHERE (([packId] = @Original_packId));
	
SELECT packId, packSize, sizeUnitId, packUseId, packTypeId, roundedSize, remarks FROM packs WHERE (packId = @packId)

Exec BE_Product_UpdateNames

GO

