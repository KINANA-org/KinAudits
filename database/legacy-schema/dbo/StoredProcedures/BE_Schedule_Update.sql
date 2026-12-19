






CREATE PROCEDURE [dbo].[BE_Schedule_Update]
(
	@monthNo bigint,
	@year bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@Original_scheduleId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [schedules] SET [monthNo] = @monthNo, [year] = @year, [isActive] = @isActive, [remarks] = @remarks WHERE (([scheduleId] = @Original_scheduleId));
	
SELECT scheduleId, monthNo, year, isActive, remarks FROM schedules WHERE (scheduleId = @Original_scheduleId)

GO

