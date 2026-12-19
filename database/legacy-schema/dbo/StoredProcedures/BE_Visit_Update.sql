






CREATE PROCEDURE [dbo].[BE_Visit_Update]
(
	@employeeId bigint,
	@scheduleId bigint,
	@outletId bigint,
	@visitFreqNo bigint,
	@assignedDate datetime,
	@isActive bit,
	@Original_visitId bigint,
	@visitId bigint
)
AS
	SET NOCOUNT OFF;
UPDATE [visits] SET [employeeId] = @employeeId, [scheduleId] = @scheduleId, [outletId] = @outletId, [visitFreqNo] = @visitFreqNo, [assignedDate] = @assignedDate, [isActive] = @isActive WHERE (([visitId] = @Original_visitId));
	
SELECT visitId, employeeId, scheduleId, outletId, visitFreqNo, assignedDate, isActive FROM visits WHERE (visitId = @visitId)

GO

