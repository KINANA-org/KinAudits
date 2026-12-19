


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_GetregionNames]
@regionId			int
AS
BEGIN

SELECT        regionId, regionNameEN, isActive
FROM            regions
WHERE        (isActive = 1) AND (regionId = @regionId)

END

GO

