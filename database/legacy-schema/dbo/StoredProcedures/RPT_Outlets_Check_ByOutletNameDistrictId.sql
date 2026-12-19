

CREATE PROCEDURE [dbo].[RPT_Outlets_Check_ByOutletNameDistrictId]
@outletName			nvarchar(255),
@districtId			int
AS
BEGIN

SELECT        COUNT(outletId) AS Expr1
FROM            outlets
WHERE        (outletName = @outletName) AND (districtId = @districtId)

END

GO

