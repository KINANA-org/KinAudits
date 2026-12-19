






CREATE PROCEDURE [dbo].[BE_ManufacturerQuestions_Insert]
(
	@manufacturerId bigint,
	@questionId bigint
)
AS
	SET NOCOUNT OFF;



INSERT INTO [manufacturersQuestions] ([manufacturerId], [questionId]) VALUES (@manufacturerId,@questionId)

GO

