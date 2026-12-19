






CREATE PROCEDURE [dbo].[BE_Questions_SelectByReportId]
@reportId bigINt
AS
	SET NOCOUNT ON;
SELECT       Q.[questionId]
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
from questions as Q
Inner JOIN reportsQuestions as RQ 
On RQ.questionId  = Q.questionId
WHERE RQ.reportId = @reportId
Order by RQ.questionOrder

GO

