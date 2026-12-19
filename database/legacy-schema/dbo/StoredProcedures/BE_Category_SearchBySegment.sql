






CREATE PROCEDURE [dbo].[BE_Category_SearchBySegment] 

@industryId bigint = -1,
@segmentId bigint = -1,
@categoryName nvarchar(255) = Null,
@classificationId bigInt
AS
BEGIN
	SET NOCOUNT ON;

SELECT        categories.*, industries.*, segments.*, classifications.*

FROM            categories 
				Inner JOIN classifications on classifications.classificationId = categories.classificationId
				INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId

						 WHERE(@industryId =-1 OR industries.industryId = @industryId  )
						AND (@segmentId =-1 OR segments.segmentId = @segmentId  )
						--AND (categories.parentCategoryId is null)
      AND (@categoryName IS NULL OR categoryName LIKE '%' + @categoryName + '%' OR @categoryName IS NULL OR categoryNameEN LIKE '%' + @categoryName + '%')
	  AND (categories.classificationId = @classificationId   or @classificationId is null)
End

GO

