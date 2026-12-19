


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Reports_SelectAll]

@campaignId		int,
@surveyId		int

AS
BEGIN


SELECT DISTINCT reports.reportId, reports.reportName,reports.reportNameEN
FROM            reports INNER JOIN
                         surveysReports ON reports.reportId = surveysReports.reportId LEFT OUTER JOIN
                         reportSets ON surveysReports.surveyReportId = reportSets.surveyReportId
WHERE        (surveysReports.surveyId = @surveyId) --and reportSets.campaignId=@campaignId

END

GO

