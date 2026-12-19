
Create PROCEDURE [dbo].[UpdateBrandQuestions]
(
	@brandId bigint,
	@questionId bigint,
	@isActive bit
)
AS

	SET NOCOUNT OFF;
	IF Exists( SELECT TOP 1 questionID FROM [brandsQuestions] WHERE brandId = @brandId and questionId =@questionId)
	BEGIN
	UPDATE [brandsQuestions] SET [isActive]= @isActive WHERE (([questionId] = @questionId)) AND (([brandId] = @brandId));
	END
	ELSE
	INSERT INTO [brandsQuestions] ([brandId], [questionId],[isActive]) VALUES (@brandId,@questionId,@isActive)

GO

