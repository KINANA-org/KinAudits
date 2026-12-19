
create PROCEDURE [dbo].[MOB_Visits_StartVisit]

		@visitId bigint,
		@latitude float,
		@longitude float
	
           

AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;
	

UPDATE visitDetails 
SET startTime=GETDATE() ,startLatitude=@latitude , startLongitude=@longitude
 WHERE visitId = @visitId 


 end

GO

