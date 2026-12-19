






CREATE PROCEDURE [dbo].[BE_Deal_SelectAll]

AS
	SET NOCOUNT OFF;


SELECT [dealId],[dealName], [dealNameEN],deals.[customerId],[accessVisitLog],[autoReporting],[monitorProgress],[isPublished],[publishNotes], deals.[isActive],ISNULL(deals.[remarks],'')'remarks', C.customerName
 FROM deals
 inner join customers as C
 On c.customerId = deals.customerId
 order by dealId desc

GO

