






CREATE PROCEDURE [dbo].[BE_Deal_SelectByCustomerId]
@customerId bigInt
AS
	SET NOCOUNT OFF;


SELECT [dealId],[dealName], [dealNameEN],deals.[customerId],[accessVisitLog],[monitorProgress],[isPublished],[publishNotes], deals.[isActive],ISNULL(deals.[remarks],'')'remarks', C.customerName, deals.autoReporting
 FROM deals
 inner join customers as C
 On c.customerId = deals.customerId
where deals.customerId = @customerId

 order by dealId desc

GO

