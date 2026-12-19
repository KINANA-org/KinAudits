






CREATE PROCEDURE [dbo].[BE_ProductQuestion_Delete]
(
	@Original_surveyQuestionId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [productsQuestions] WHERE (([surveyQuestionId] = @Original_surveyQuestionId))

GO

