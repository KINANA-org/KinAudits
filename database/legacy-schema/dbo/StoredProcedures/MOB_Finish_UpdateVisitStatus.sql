CREATE PROCEDURE [dbo].[MOB_Finish_UpdateVisitStatus]
(
		@visitId bigint,
		@statusId bigint,
		@latitude float,
		@longitude float
           
)
AS
	SET NOCOUNT OFF;
	

UPDATE visitDetails 
SET statusId =@statusId,endTime=GETDATE() ,endLatitude=@latitude,endLongitude=@longitude
 WHERE visitId = @visitId and statusId<>3
 --------------Update outlet location -------------------------------
 Update OU set coord_Lat=@latitude ,coord_Long=@longitude From outlets OU inner join visits VIS on ou.outletId=VIS.outletId and VIS.visitId=@visitId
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

