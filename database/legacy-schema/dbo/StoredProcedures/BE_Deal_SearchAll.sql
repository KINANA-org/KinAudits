







 CREATE PROCEDURE [dbo].[BE_Deal_SearchAll]
  @searchText nvarchar(255) = null,
  @customerId int
AS
	BEGIN
	SET NOCOUNT ON;
		SELECT [dealId],[dealName], [dealNameEN],deals.[customerId],[accessVisitLog],[autoReporting],[monitorProgress],[isPublished],[publishNotes], deals.[isActive],ISNULL(deals.[remarks],'')'remarks', C.customerName
		FROM deals
	    inner join customers as C
		On c.customerId = deals.customerId
		
		where ([dealName] Like '%'+@searchText+'%'
		or [dealNameEN] Like '%'+@searchText+'%'
		or C.customerName Like '%'+@searchText+'%')
		and (  @customerId IS null or deals.[customerId] = @customerId)
		 order by dealId desc
End

GO

