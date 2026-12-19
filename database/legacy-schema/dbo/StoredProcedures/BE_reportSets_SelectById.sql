






CREATE PROCEDURE [dbo].[BE_reportSets_SelectById]
@reportSetId bigINt	  
AS
	SET NOCOUNT ON;
	SELECT reportSets.*
	--[reportSetId]
 --     ,reportSets.[surveyReportId]
 --     ,reportSets.[campaignId]
 --     ,reportSets.[reportSetName]
 --     ,reportSets.[reportSetNameEN]
 --     ,reportSets.[calculationMethodId]
 --     ,ISNULL(reportSets.[outletId],'')'outletId'
 --     ,reportSets.[outletTypeId]
 --     ,ISNULL(reportSets.[chainId],'')'chainId'
 --     ,ISNULL(reportSets.[industryId],'')'industryId'
 --     ,ISNULL(reportSets.[segmentId],'')'segmentId'
 --     ,ISNULL(reportSets.[classificationId],'')'classificationId'
	--  ,
	--  ISNUll(reportSets.[packUseId] ,'')'packUseId'
 --     ,ISNULL(reportSets.[categoryId],'')'categoryId'
 --     ,ISNULL(reportSets.[answer],'')'answer'
 --     ,reportSets.[presentationFormId]
 --     ,reportSets.[surveyId]
	--  ,reportSets.groupedBy
 --     ,reportSets.[isPublished]
 --     ,ISNULL(reportSets.[publishNotes],'')'publishNotes'
 --     ,ISNULL(reportSets.[headerNotes],'')'headerNotes'
 --     ,reportSets.[isActive]
 --     ,ISNULL(reportSets.[remarks],'')'remarks'
	
	 , reports.reportName,reports.reportId from reportSets
	 Inner join surveysReports on surveysReports.surveyReportId = reportsets.surveyReportId
	 inner join reports on surveysReports.reportId = reports.reportId
	 where reportSets.reportSetId = @reportSetId

GO

