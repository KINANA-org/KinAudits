






CREATE PROCEDURE [dbo].[BE_Classifications_SelectbyId]
(
      @classificationId   bigInt

)
AS
	SET NOCOUNT OFF;

 
	SELECT classifications.* , segments.industryId from classifications 
	inner JOIn segments
	on segments.segmentId = classifications.segmentId
	WHERE   @classificationId = classificationId

GO

