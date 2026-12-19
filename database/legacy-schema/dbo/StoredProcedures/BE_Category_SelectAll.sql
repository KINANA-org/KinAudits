






CREATE PROCEDURE [dbo].[BE_Category_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        categories.*, segments.* , classifications.*
FROM            categories 
				Inner JOIn classifications on classifications.classificationId = categories.classificationId
				INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId

GO

