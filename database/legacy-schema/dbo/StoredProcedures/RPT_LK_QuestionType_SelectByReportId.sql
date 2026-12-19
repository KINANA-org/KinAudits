


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_QuestionType_SelectByReportId]

@reportId			int

AS
BEGIN

SELECT DISTINCT reports.reportTypeId as questionId,'' as questionTextEN,'' as questionShortText
FROM            reports INNER JOIN
                         reportsQuestions ON reports.reportId = reportsQuestions.reportId INNER JOIN
                         reportTypes ON reports.reportTypeId = reportTypes.reportTypeId INNER JOIN
                         questions ON reportsQuestions.questionId = questions.questionId
WHERE        (reports.reportId = @reportId)

END

GO

