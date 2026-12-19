






CREATE PROCEDURE [dbo].[BE_ManufacturerQuestions_Delete]
(
	@manufacturerId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [manufacturersQuestions] where manufacturerId = @manufacturerId ;

GO

