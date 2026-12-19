







 CREATE PROCEDURE [dbo].[BE_Questions_Search]
  @searchText nvarchar(255) = null,
  @QuestionTypeId int,
  @isActive bit
AS
	BEGIN
	SET NOCOUNT ON;
		SELECT questions.* , Q.questionTypeName
		FROM questions
	    inner join questionTypes as Q
		On Q.questionTypeId = questions.questionTypeId
		
		where (questions.questionText Like '%'+@searchText+'%'
		or questions.questionTextEN Like '%'+@searchText+'%'
		or questions.questionShortText Like '%'+@searchText+'%')
		and (questions.questionTypeId = @QuestionTypeId or @QuestionTypeId is null )

		and questions.isActive = @isActive
		order by questionId desc
End

GO

