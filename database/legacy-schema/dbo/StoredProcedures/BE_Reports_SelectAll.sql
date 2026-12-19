






CREATE PROCEDURE [dbo].[BE_Reports_SelectAll]
@surveyId int

AS
SELECT DISTINCT reports.[reportId]
		,reports.[reportName]
      ,reports.[reportNameEN]
      ,reports.[reportTypeId]
      ,reports.[isAppRecord]
      ,reports.[isActive]
	  ,reports.[isDefault]
      ,ISNULL(reports.[remarks],'')'remarks'

 ,surveysReports.surveyId FROM reports
inner Join surveysReports
 on surveysReports.reportId = reports.reportId and surveysReports.surveyId = @surveyId
 order by reportId desc

GO

