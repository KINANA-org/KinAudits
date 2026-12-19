


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[RPT_LK_Industries_SelectAll]

AS
BEGIN

SELECT        industryId, industryName, industryNameEN
FROM            industries
WHERE        (isActive = 1)

END

GO

