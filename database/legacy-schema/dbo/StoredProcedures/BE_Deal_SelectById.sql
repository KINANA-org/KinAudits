






CREATE PROCEDURE [dbo].[BE_Deal_SelectById]
@dealId bigInt
AS
	SET NOCOUNT OFF;


SELECT [dealId],[dealName], [dealNameEN],deals.[customerId],[accessVisitLog],[autoReporting],[monitorProgress],[isPublished],ISNULL([publishNotes],'')'publishNotes', deals.[isActive],ISNULL(deals.[remarks],'')'remarks', C.customerName
 FROM deals
 inner join customers as C
 On c.customerId = deals.customerId
where dealId = @dealId

GO

