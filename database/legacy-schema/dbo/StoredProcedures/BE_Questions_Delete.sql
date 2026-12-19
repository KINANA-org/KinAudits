






Create PROCEDURE [dbo].[BE_Questions_Delete]
@questionId bigInt
AS
	SET NOCOUNT OFF;


delete from questions
where questionId = @questionId

GO

