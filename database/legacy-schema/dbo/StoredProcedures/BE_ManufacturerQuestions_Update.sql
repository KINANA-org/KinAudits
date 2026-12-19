






CREATE PROCEDURE [dbo].[BE_ManufacturerQuestions_Update]
(
	@manufacturerId bigint,
	@questionId bigint,
	@isActive bit
)
AS

	SET NOCOUNT OFF;
	IF Exists( SELECT TOP 1 questionID FROM [manufacturersQuestions] WHERE manufacturerId = @manufacturerId and questionId =@questionId)
	BEGIN
	UPDATE [manufacturersQuestions] SET [isActive]= @isActive WHERE (([questionId] = @questionId)) AND (([manufacturerId] = @manufacturerId));
	END
	ELSE
	INSERT INTO [manufacturersQuestions] ([manufacturerId], [questionId],[isActive]) VALUES (@manufacturerId,@questionId,@isActive)

GO

