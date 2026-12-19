



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Region_NameEN_ById]
@regionId			int
AS
BEGIN

SELECT        regionId, regionName, regionNameEN, isActive
FROM            regions
WHERE        (isActive = 1) AND (regionId = @regionId)

END

GO

