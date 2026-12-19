






CREATE PROCEDURE [dbo].[BE_ProductQuestion_Update]
(
	@productId bigint,
	@questionId bigint,
	@isActive bit
)
AS

	SET NOCOUNT OFF;
	IF Exists( SELECT TOP 1 questionID FROM [productsQuestions] WHERE productId = @productId and questionId =@questionId)
	BEGIN
	UPDATE [productsQuestions] SET [isActive]= @isActive WHERE (([questionId] = @questionId)) AND (([productId] = @productId));
	END
	ELSE
	INSERT INTO [productsQuestions] ([productId], [questionId],[isActive]) VALUES (@productId,@questionId,@isActive)

GO

