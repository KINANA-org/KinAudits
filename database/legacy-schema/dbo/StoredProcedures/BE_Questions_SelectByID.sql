






CREATE PROCEDURE [dbo].[BE_Questions_SelectByID]
@questionId bigINt
AS
	SET NOCOUNT ON;
SELECT       [questionId]
      , ISNULL([dependQuestionId],'')'dependQuestionId'
      ,[questionText]
      ,[questionTextEN]
      ,[questionShortText]
      ,[questionTypeId]
      ,[answerFormatId]
      ,ISNULL([choiceListId],'')'choiceListId'
      ,[isVisitLog]
      ,[isAppRecord]
      ,[isActive]
      ,[remarks]
FROM            questions
where questions.questionId = @questionId

GO

