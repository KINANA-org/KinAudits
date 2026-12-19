






CREATE PROCEDURE [dbo].[BE_Deal_SelectByUserId]
@userId varchar
AS
	SET NOCOUNT OFF;


SELECT [dealId],[dealName], [dealNameEN],deals.[customerId],[accessVisitLog],[monitorProgress],[isPublished],[publishNotes], deals.[isActive],ISNULL(deals.[remarks],'')'remarks', C.customerName
 FROM deals
 inner join customers as C
 On c.customerId = deals.customerId
 inner join customerUsers as CU
 On CU.customerId= C.customerId
where CU.customerUserId= @userId

GO

