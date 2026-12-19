






CREATE PROCEDURE [dbo].[BE_Category_SearchAll] 

@industryId bigint = -1,
@segmentId bigint = -1,
@categoryName nvarchar(255) = Null,
@classificationId bigINt = -1
AS
BEGIN
	SET NOCOUNT ON;

SELECT          
	   categories.[categoryId]
      ,categories.[categoryName]
      ,categories.[categoryNameEN]
      ,categories.[categoryShortName]
      ,categories.[classificationId]
      ,categories.[isActive]
      ,categories.[remarks]
				,classifications.*	, industries.*, segments.* 
FROM            categories

 Inner JOIN classifications on classifications.classificationId = categories.classificationId
						  INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId
 INNER JOIN
                         industries ON segments.industryId = industries.industryId

						 WHERE(@industryId =-1 OR industries.industryId = @industryId  )
						AND (@segmentId =-1 OR segments.segmentId = @segmentId  )
      AND (@categoryName IS NULL OR categoryName LIKE '%' + @categoryName + '%' OR @categoryName IS NULL OR categoryNameEN LIKE '%' + @categoryName + '%')
	  AND (categories.classificationId = @classificationId or @classificationId =-1  )
	 
End

GO

