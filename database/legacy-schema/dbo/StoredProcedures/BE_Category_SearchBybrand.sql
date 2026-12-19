






CREATE PROCEDURE [dbo].[BE_Category_SearchBybrand] 

@brandId bigInt
AS
BEGIN
	SET NOCOUNT ON;

SELECT        DISTINCT C.*, industries.*, segments.*, classifications.*

FROM            products as P
				Inner JOIn categories as C On C.categoryId = P.categoryId
				 
				Inner JOIN classifications on classifications.classificationId = C.classificationId
				INNER JOIN
                         segments ON classifications.segmentId = segments.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId
						 --Inner Join brands as B 
						 --On B.segmentId = segments.segmentId

						 WHERE P.brandId= @brandId
					
End

GO

