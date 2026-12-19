






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Segment_SearchAll] 

@industryId bigint = -1,
@segmentName nvarchar(255) = Null,
@storedInCoolers bit =Null
--@isActive bit  = 1



AS
BEGIN
	SET NOCOUNT ON;

SELECT        segments.segmentId, segments.segmentName, segments.segmentNameEN, segments.industryId, segments.storedInCoolers, segments.isActive, segments.remarks, industries.industryName, 
                         industries.industryId AS Expr1
FROM            segments INNER JOIN
                         industries ON segments.industryId = industries.industryId

						 WHERE(@industryId =-1 OR industries.industryId = @industryId  )
      AND (@segmentName IS NULL OR segmentName LIKE '%' + @segmentName + '%' OR @segmentName IS NULL OR segmentNameEN LIKE '%' + @segmentName + '%')
      AND (@storedInCoolers IS NULL OR storedInCoolers = @storedInCoolers)
	 -- AND (segments.isActive = @isActive)

END

GO

