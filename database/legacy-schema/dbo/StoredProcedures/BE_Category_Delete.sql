






CREATE PROCEDURE [dbo].[BE_Category_Delete]
(
	@Original_categoryId bigint
)
AS
	SET NOCOUNT OFF;


DELETE FROM [categories] WHERE (([categoryId] = @Original_categoryId))

GO

