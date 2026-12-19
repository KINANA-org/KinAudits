

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_districts_GetById] 

@districtId		int

AS
BEGIN

SELECT        districtId, districtName, districtNameEN
FROM            districts
WHERE        (districtId = @districtId)


END

GO

