






CREATE PROCEDURE [dbo].[BE_OutletType_Insert]
(
	@outletTypeId bigint,
	@outletTypeName nvarchar(255),
	@outletTypeNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255)
)
AS
	SET NOCOUNT OFF;
INSERT INTO [outletTypes] ([outletTypeId], [outletTypeName], [outletTypeNameEN], [isActive], [remarks]) VALUES (@outletTypeId, @outletTypeName, @outletTypeNameEN, @isActive, @remarks);
	
SELECT outletTypeId, outletTypeName, outletTypeNameEN, isActive, remarks FROM outletTypes WHERE (outletTypeId = @outletTypeId)

GO

