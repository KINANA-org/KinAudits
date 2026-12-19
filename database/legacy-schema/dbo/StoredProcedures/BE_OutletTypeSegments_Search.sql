






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_OutletTypeSegments_Search] 


@outletType bigint = -1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        outletTypesSegments.outletTypeId, outletTypesSegments.segmentId, segments.segmentName, industries.industryName
FROM            outletTypesSegments INNER JOIN
                         segments ON outletTypesSegments.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId
						 WHERE
						 (@outletType =-1 OR outletTypesSegments.outletTypeId = @outletType)		
End

GO

