

CREATE PROCEDURE [dbo].[RPT_Districts_GetByDistrictName]

@districtName		nvarchar(255)

AS
BEGIN

SELECT        districtId, districtName
FROM            districts
WHERE        (districtName = @districtName)

END

GO

