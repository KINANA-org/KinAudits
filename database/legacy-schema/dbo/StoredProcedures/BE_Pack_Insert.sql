






CREATE PROCEDURE [dbo].[BE_Pack_Insert]
(
	@packSize float,
	@sizeUnitId bigint,
	@packUseId bigint,
	@packTypeId bigint,
	@roundedSize float=null,
	@remarks nvarchar(255)=null,
	@packoutID bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
	BEGIN TRY
INSERT INTO [packs] ([packSize], [sizeUnitId], [packUseId], [packTypeId], [roundedSize], [remarks]) Output Inserted.packId VALUES (@packSize, @sizeUnitId, @packUseId, @packTypeId, @roundedSize, @remarks)
select @packoutID = SCOPE_IDENTITY()
	END TRY
	BEGIN CATCH
select @packoutID =-1
END CATCH;

GO

