






CREATE PROCEDURE [dbo].[BE_Industry_Delete]
(
	@Original_industryId bigint
)
AS
	SET NOCOUNT OFF;



   DELETE FROM [industries] WHERE (([industryId] = @Original_industryId))

GO

