






CREATE PROCEDURE [dbo].[BE_Category_SelectByID]

@categoryId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT        categories.*, industries.*, segments.*, classifications.*

FROM            categories 
				Inner JOIN classifications on classifications.classificationId = categories.classificationId
				INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId

WHERE        (categories.categoryId = @categoryId)

END

GO

