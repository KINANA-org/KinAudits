






CREATE PROCEDURE [dbo].[BE_Visit_UpdateStatus]
(
	@statusId bigint,
	@statusName nvarchar(100),
	@statusNameEN varchar(100),
	@isActive bit,
	@Original_statusId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [statuses] SET [statusId] = @statusId, [statusName] = @statusName, [statusNameEN] = @statusNameEN, [isActive] = @isActive WHERE (([statusId] = @Original_statusId));
	
SELECT statusId, statusName, statusNameEN, isActive FROM statuses WHERE (statusId = @statusId)

GO

