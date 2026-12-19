






CREATE PROCEDURE [dbo].[BE_OutletType_Delete]
(
	@Original_outletTypeId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [outletTypes] WHERE (([outletTypeId] = @Original_outletTypeId))

GO

