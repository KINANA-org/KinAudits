

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_districts_GetById] 

@districtId		int

AS
BEGIN

SELECT        districtId, districtName,ISNULL(NULLIF(Cast( districtNameEN as nvarchar),''),districtName) as districtNameEN
FROM            districts
WHERE        (districtId = @districtId)


END

GO

