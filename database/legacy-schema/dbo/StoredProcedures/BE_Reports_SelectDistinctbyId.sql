






Create PROCEDURE [dbo].[BE_Reports_SelectDistinctbyId]
@reportId int

AS
SELECT DISTINCT reports.[reportId]
		,reports.[reportName]
      ,reports.[reportNameEN]
      ,reports.[reportTypeId]
      ,reports.[isAppRecord]
      ,reports.[isActive]
      ,ISNULL(reports.[remarks],'')'remarks'
 ,0 'surveyId' ,
 reportTypes.hasAnswerChoices
 
  FROM reports
 inner join reportTypes 
 On reportTypes.reportTypeId = reports.reportTypeId
 inner join surveysReports as SR
 On SR.reportId = reports.reportId


WHERE reports.reportId = @reportId

GO

