
CREATE PROCEDURE [dbo].[MOB_UpdateVisitStatus]
(
		@visitId bigint,
		@statusId bigint,
		@startTime datetime,
		@endTime datetime
           
)
AS
	SET NOCOUNT OFF;
	

UPDATE visitDetails 
SET statusId =@statusId,startTime=@startTime,endTime=GETDATE() 
 WHERE visitId = @visitId and statusId<>3

 
----------------------- code for debuging visits ---------------------------------
begin try
update visitDetails
set remarks=((select convert(int,isnull(remarks,0)) from visitDetails where visitId = @visitId)+1)
where visitId = @visitId
end try
begin catch
end catch

---------------------------end of debug code -------------------------------------

GO

