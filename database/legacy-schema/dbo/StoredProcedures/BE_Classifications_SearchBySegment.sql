






Create PROCEDURE [dbo].[BE_Classifications_SearchBySegment]
(
      @segmentId   bigInt

)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
 
	SELECT * from classifications 
	WHERE   @segmentId = segmentId 
			and isActive = 1

GO

