






Create PROCEDURE [dbo].[BE_UserRole_SelectByID]
@Id nvarchar(128)
AS
	SET NOCOUNT ON;
SELECT        AspNetRoles.*
FROM            AspNetRoles where id = @Id

GO

