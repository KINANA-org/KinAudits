






Create PROCEDURE [dbo].[BE_Deal_Delete]
@dealId bigInt
AS
	SET NOCOUNT OFF;


delete from deals
where dealId = @dealId

GO

