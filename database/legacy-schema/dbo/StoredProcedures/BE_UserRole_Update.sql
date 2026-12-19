






CREATE PROCEDURE [dbo].[BE_UserRole_Update]
(
	@Id nvarchar(128),
	@Name nvarchar(256),
	@displayName nvarchar(256),
	@isActive bit,
	@Original_Id nvarchar(128)
)
AS
	SET NOCOUNT OFF;
UPDATE [AspNetRoles] SET [Id] = @Id, [Name] = @Name, [displayName] = @displayName, [isActive] = @isActive WHERE (([Id] = @Original_Id));
	
SELECT Id, Name, displayName, isActive FROM AspNetRoles WHERE (Id = @Id)

GO

