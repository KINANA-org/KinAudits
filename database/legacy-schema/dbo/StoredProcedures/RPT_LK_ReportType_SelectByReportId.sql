


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_ReportType_SelectByReportId]

@reportId			int

AS
BEGIN

SELECT       reportsQuestions.questionId, questions.questionTextEN, questions.questionShortText
FROM            reports INNER JOIN
                         reportsQuestions ON reports.reportId = reportsQuestions.reportId INNER JOIN
                         reportTypes ON reports.reportTypeId = reportTypes.reportTypeId INNER JOIN
                         questions ON reportsQuestions.questionId = questions.questionId
WHERE        (reports.reportId = @reportId)

END

GO

