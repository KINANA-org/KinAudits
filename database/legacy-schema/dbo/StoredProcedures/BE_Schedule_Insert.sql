






CREATE PROCEDURE [dbo].[BE_Schedule_Insert]
(
	@monthNo bigint,
	@year bigint,
	@isActive bit,
	@remarks nvarchar(255),
	@scheduleOutputID bigint OUTPUT
)
AS
	SET NOCOUNT OFF;
	BEGIN TRY
INSERT INTO [schedules] ([monthNo], [year], [isActive], [remarks]) VALUES (@monthNo, @year, @isActive, @remarks);
	select @scheduleOutputID = SCOPE_IDENTITY()
	END TRY
	BEGIN CATCH
select @scheduleOutputID =  scheduleId FROM schedules WHERE monthNo = @monthNo AND [year] = @year and isActive= 1
END CATCH;

GO

