






CREATE PROCEDURE [dbo].[BE_ProductQuestion_Insert]
(
	@productId bigint,
	@questionId bigint,
	@isActive bit
)
AS
	SET NOCOUNT OFF;
INSERT INTO [productsQuestions] ([productId], [questionId], [isActive]) VALUES (@productId, @questionId, @isActive);
	
SELECT surveyQuestionId, productId, questionId, isActive FROM productsQuestions WHERE (surveyQuestionId = SCOPE_IDENTITY())

GO

