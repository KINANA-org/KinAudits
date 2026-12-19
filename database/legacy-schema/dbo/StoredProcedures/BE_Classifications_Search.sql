






Create PROCEDURE [dbo].[BE_Classifications_Search]
(
		@searchText nvarchar(255)
      ,@segmentId   bigInt,
	  @isActive bit

)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
 
	SELECT * from classifications 
	WHERE (classificationName  LIKE '%'+@searchText+'%'  
			OR classificationNameEN  LIKE '%'+@searchText+'%'
			OR @searchText IS NULL)
			AND ( @segmentId = segmentId OR @segmentId is NULL)
			and isActive = @isActive

GO

