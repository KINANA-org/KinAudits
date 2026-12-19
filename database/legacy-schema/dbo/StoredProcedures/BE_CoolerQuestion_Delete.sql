






CREATE PROCEDURE [dbo].[BE_CoolerQuestion_Delete]
(
	@Original_surveyQuestionId bigint
)
AS
	SET NOCOUNT OFF;
DELETE FROM [coolersQuestions] WHERE (([surveyQuestionId] = @Original_surveyQuestionId))

GO

