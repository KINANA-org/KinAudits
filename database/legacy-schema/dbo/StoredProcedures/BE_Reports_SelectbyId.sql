






CREATE PROCEDURE [dbo].[BE_Reports_SelectbyId]
@reportId int

AS
SELECT DISTINCT reports.[reportId]
		,reports.[reportName]
      ,reports.[reportNameEN]
      ,reports.[reportTypeId]
      ,reports.[isAppRecord]
      ,reports.[isActive]
	  ,reports.[isDefault]
      ,ISNULL(reports.[remarks],'')'remarks'
 ,0 'surveyId' ,
 reportTypes.hasAnswerChoices
 
  FROM reports
 inner join reportTypes 
 On reportTypes.reportTypeId = reports.reportTypeId



WHERE reports.reportId = @reportId

GO

