
CREATE PROCEDURE [dbo].[NewUpdateCommand]
(
	@districtName nvarchar(255),
	@districtNameEN varchar(255),
	@regionId bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@Original_districtId bigint,
	@districtId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [districts] SET [districtName] = @districtName, [districtNameEN] = @districtNameEN, [regionId] = @regionId, [isActive] = @isActive, [remarks] = @remarks WHERE (([districtId] = @Original_districtId));
	
SELECT districtId, districtName, districtNameEN, regionId, isActive, remarks FROM districts WHERE (districtId = @districtId)

GO

