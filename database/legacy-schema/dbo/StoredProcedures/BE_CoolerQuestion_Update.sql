






CREATE PROCEDURE [dbo].[BE_CoolerQuestion_Update]
(
	@manufacturerId bigint,
	@questionId bigint,
	@isActive bit
)
AS

	SET NOCOUNT OFF;
	IF Exists( SELECT TOP 1 questionID FROM [coolersQuestions] WHERE manufacturerId = @manufacturerId and questionId =@questionId)
	BEGIN
	UPDATE [coolersQuestions] SET [isActive]= @isActive WHERE (([questionId] = @questionId)) AND (([manufacturerId] = @manufacturerId));
	END
	ELSE
	INSERT INTO [coolersQuestions] ([manufacturerId], [questionId],[isActive]) VALUES (@manufacturerId,@questionId,@isActive)

GO

