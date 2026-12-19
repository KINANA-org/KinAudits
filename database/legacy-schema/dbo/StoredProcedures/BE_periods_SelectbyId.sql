






Create PROCEDURE [dbo].[BE_periods_SelectbyId]
@periodId bigInt
AS
	SET NOCOUNT ON;
SELECT        P.*
FROM            periods as P

WHERE P.periodId = @periodId

GO

