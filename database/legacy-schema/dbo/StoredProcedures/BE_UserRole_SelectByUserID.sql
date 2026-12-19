






CREATE PROCEDURE [dbo].[BE_UserRole_SelectByUserID]

@UserID nvarchar(128)

AS

	SET NOCOUNT ON;
SELECT        AspNetRoles.Id, AspNetRoles.Name, AspNetRoles.displayName, AspNetRoles.isActive
FROM            AspNetRoles INNER JOIN
                         AspNetUserRoles ON AspNetRoles.Id = AspNetUserRoles.RoleId

						 where  AspNetUserRoles.UserId = @UserID

GO

