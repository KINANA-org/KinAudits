






CREATE PROCEDURE [dbo].[BE_Reports_SelectbyCampaignId]
@surveyId int,
@campaignId bigInt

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
 on surveysReports.reportId = reports.reportId
  and surveysReports.surveyId = @surveyId

  WHERE surveysReports.surveyReportId IN (
  SELECT DISTINCT RS.surveyReportId from reportSets as RS
  inner join campaigns as C
  On C.campaignId = RS.campaignId  and C.campaignId=@campaignId
  )
  order by reportId desc

GO

