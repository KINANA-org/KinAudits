







 CREATE PROCEDURE [dbo].[BE_Deal_Search]
  @searchText nvarchar(255) = null,
  @customerId int,
  @isActive bit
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
		and (deals.[customerId] = @customerId or @customerId is null )

		and deals.isActive = @isActive
		 order by dealId desc
End

GO

