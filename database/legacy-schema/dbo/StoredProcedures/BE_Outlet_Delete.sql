






CREATE PROCEDURE [dbo].[BE_Outlet_Delete]
(
	@Original_outletId bigint
)
AS
	SET NOCOUNT OFF;

DELETE FROM [outlets] WHERE (([outletId] = @Original_outletId))

GO

