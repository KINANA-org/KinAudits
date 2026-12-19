






CREATE PROCEDURE [dbo].[BE_Campaign_SelectbyuserId]
@userId bigint
AS
	SET NOCOUNT ON;
SELECT        Cam.*
FROM            campaigns as Cam
inner join deals  as D on D.dealId = Cam.dealId
Inner JOin customers as C On C.customerId = D.customerId
Inner JOIN customerUsers as CU On CU.customerId = C.customerId
WHERE 
 (CU.customerUserId = @userId)
 order by campaignId desc

GO

