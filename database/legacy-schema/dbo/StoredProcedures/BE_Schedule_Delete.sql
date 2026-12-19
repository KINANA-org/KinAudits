






CREATE PROCEDURE [dbo].[BE_Schedule_Delete]
(
	@Original_scheduleId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [schedules] WHERE (([scheduleId] = @Original_scheduleId))

GO

