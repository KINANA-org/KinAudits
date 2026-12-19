






CREATE PROCEDURE [dbo].[BE_CoolerQuestion_Insert]
(
	@manufacturerId bigint,
	@questionId bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;
INSERT INTO [coolersQuestions] ([manufacturerId], [questionId], [isActive]) VALUES (@manufacturerId, @questionId, @isActive);
	
SELECT surveyQuestionId, manufacturerId, questionId, isActive FROM coolersQuestions WHERE (surveyQuestionId = SCOPE_IDENTITY())

GO

