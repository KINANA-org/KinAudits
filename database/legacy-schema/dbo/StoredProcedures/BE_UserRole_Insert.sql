






CREATE PROCEDURE [dbo].[BE_UserRole_Insert]
(
	@Id nvarchar(128),
	@Name nvarchar(256),
	@displayName nvarchar(256),
	@isActive bit
)
AS
	SET NOCOUNT OFF;
INSERT INTO [AspNetRoles] ([Id], [Name], [displayName], [isActive]) VALUES (@Id, @Name, @displayName, @isActive);
	
SELECT Id, Name, displayName, isActive FROM AspNetRoles WHERE (Id = @Id)

GO

