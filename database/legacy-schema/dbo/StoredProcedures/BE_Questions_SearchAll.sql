







 CREATE PROCEDURE [dbo].[BE_Questions_SearchAll]
  @searchText nvarchar(255) = null,
  @QuestionTypeId int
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
		order by questionId desc

End

GO

