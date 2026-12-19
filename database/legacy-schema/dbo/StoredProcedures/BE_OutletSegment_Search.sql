






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_OutletSegment_Search] 


@outletId bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        segments.segmentName, industries.industryName, outletsSegments.*
FROM            segments INNER JOIN
                         industries ON segments.industryId = industries.industryId INNER JOIN
                         outletsSegments ON segments.segmentId = outletsSegments.segmentId
						 WHERE
						 (@outletId =-1 OR outletsSegments.outletId = @outletId)		
End

GO

