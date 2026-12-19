






CREATE PROCEDURE [dbo].[BE_OutletType_Update]
(
	@outletTypeId bigint,
	@outletTypeName nvarchar(255),
	@outletTypeNameEN varchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@Original_outletTypeId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [outletTypes] SET [outletTypeId] = @outletTypeId, [outletTypeName] = @outletTypeName, [outletTypeNameEN] = @outletTypeNameEN, [isActive] = @isActive, [remarks] = @remarks WHERE (([outletTypeId] = @Original_outletTypeId));
	
SELECT outletTypeId, outletTypeName, outletTypeNameEN, isActive, remarks FROM outletTypes WHERE (outletTypeId = @outletTypeId)

GO

