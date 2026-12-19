






CREATE PROCEDURE [dbo].[BE_Visit_Insert]
(
	@employeeId bigint,
	@scheduleId bigint,
	@outletId bigint,
	@assignedDate datetime,
	@isActive bit,
	@outputVisitId bigint output
)
AS
	SET NOCOUNT OFF;

	declare @CountofDuplicates int

	Select @CountofDuplicates = Count(*) FROM visits WHERE employeeId = @employeeId AND scheduleId =@scheduleId AND outletId=@outletId

	IF @CountofDuplicates = 0
	BEGIN
			INSERT INTO [visits] ([employeeId], [scheduleId], [outletId], [visitFreqNo], [assignedDate], [isActive]) VALUES (@employeeId, @scheduleId, @outletId, @CountofDuplicates+1
			, @assignedDate, @isActive);

			select @outputVisitId = SCOPE_IDENTITY()
	END
	ELSE
	BEGIN
			INSERT INTO [visits] ([employeeId], [scheduleId], [outletId], [visitFreqNo], [assignedDate], [isActive]) VALUES (@employeeId, @scheduleId, @outletId, @CountofDuplicates+1
			, @assignedDate, @isActive);
			select @outputVisitId = SCOPE_IDENTITY()
	END

GO

