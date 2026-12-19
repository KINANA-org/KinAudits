


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Segments_SelectAll]
@industryId		int
AS
BEGIN

SELECT        segmentId, segmentName, segmentNameEN
FROM            segments
WHERE        (isActive = 1) and
(@industryId=-99 Or industryId=@industryId)

END

GO

