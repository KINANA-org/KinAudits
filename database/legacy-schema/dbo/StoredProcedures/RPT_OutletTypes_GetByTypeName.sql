

CREATE PROCEDURE [dbo].[RPT_OutletTypes_GetByTypeName]

@outletTypeName		nvarchar(255)

AS
BEGIN

SELECT        outletTypeId, outletTypeName
FROM            outletTypes
WHERE        (outletTypeName = @outletTypeName)

END

GO

