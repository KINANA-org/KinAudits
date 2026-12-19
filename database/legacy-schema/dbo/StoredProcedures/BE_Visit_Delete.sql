






CREATE PROCEDURE [dbo].[BE_Visit_Delete]
(
	@Original_visitId bigint
)
AS
	SET NOCOUNT OFF;

declare @targetVisitFreqNo bigint
declare @visitFreqNo bigint 
declare @employeeId bigint
declare @scheduleId bigint
declare @outletId bigint

select @employeeId = employeeId, @scheduleId = scheduleId, @outletId=outletId, @targetVisitFreqNo = visitFreqNo
from visits where visits.visitId = @Original_visitId


	BEGIN TRY
DELETE FROM [visits] WHERE (([visitId] = @Original_visitId))
END TRY
BEGIN CATCH
  UPDATE [visits] SET isActive =0 WHERE (([visitId] = @Original_visitId)) 
END CATCH; 



DECLARE visit_cursor CURSOR FOR 
SELECT employeeId,scheduleId,outletId,visitFreqNo
FROM visits where  employeeId = @employeeId and scheduleId = @scheduleId and outletId =@outletId and isActive =1


OPEN visit_cursor

FETCH NEXT FROM visit_cursor 
INTO @employeeId,@scheduleId,@outletId,@visitFreqNo

WHILE @@FETCH_STATUS = 0
 BEGIN

 IF @targetVisitFreqNo < @visitFreqNo
 BEGIN
  update visits set visitFreqNo = @visitFreqNo-1 where employeeId = @employeeId and scheduleId = @scheduleId and outletId =@outletId and visitFreqNo =@visitFreqNo
        FETCH NEXT FROM visit_cursor INTO @employeeId,@scheduleId,@outletId,@visitFreqNo
 END
 ELSE
 BEGIN
 FETCH NEXT FROM visit_cursor INTO @employeeId,@scheduleId,@outletId,@visitFreqNo
 END
       
 END

CLOSE visit_cursor
DEALLOCATE visit_cursor

GO

