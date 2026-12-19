






Create PROCEDURE [dbo].[BE_Deal_ActivateDeactivate]
@dealId bigInt,
@isActive bit
AS
	SET NOCOUNT OFF;


update deals
set isActive = @isActive
where dealId = @dealId

GO

