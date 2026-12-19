


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[RPT_LK_classifications_SelectAll]
@segmentId		int
AS
BEGIN

SELECT        classificationId, classificationName, classificationNameEN
FROM            classifications

WHERE        (isActive = 1) and
(@segmentId=-99 Or segmentId=@segmentId)

END

GO

