


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_ReportsChoices_SelectAll]

@reportId	int


AS
BEGIN

SELECT DISTINCT choices.choiceId, choices.choiceText,choiceTextEN, reports.reportId
FROM            reports INNER JOIN
                         reportsQuestions ON reports.reportId = reportsQuestions.reportId INNER JOIN
                         questions ON reportsQuestions.questionId = questions.questionId INNER JOIN
                         choiceLists ON questions.choiceListId = choiceLists.choiceListId INNER JOIN
                         choices ON choiceLists.choiceListId = choices.choiceListId INNER JOIN
                         reportTypes ON reports.reportTypeId = reportTypes.reportTypeId
WHERE        (reports.reportId = @reportId) AND (reportTypes.hasAnswerChoices = 1)

END

GO

