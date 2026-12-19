






CREATE PROCEDURE [dbo].[BE_UserRole_Delete]
(
	@Original_Id nvarchar(128)
)
AS
	SET NOCOUNT OFF;
DELETE FROM [AspNetRoles] WHERE (([Id] = @Original_Id))

GO

