






Create PROCEDURE [dbo].[BE_Classifications_SearchAll]
(
		@searchText nvarchar(255)
      ,@segmentId   bigInt

)
AS
	SET NOCOUNT OFF;

			-- Check Arabic Name Duplicates
 
	SELECT * from classifications 
	WHERE (classificationName  LIKE '%'+@searchText+'%'  
			OR classificationNameEN  LIKE '%'+@searchText+'%'
			OR @searchText IS NULL)
			AND ( @segmentId = segmentId OR @segmentId is NULL)

GO

