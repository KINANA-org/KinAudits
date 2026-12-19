






CREATE PROCEDURE [dbo].[BE_reportSets_SelectAll]
@campaignId bigINt	  
AS
	SET NOCOUNT ON;
	SELECT reportSets.*
	 , reports.reportName,reports.reportId , C.classificationNameEN, S.segmentNameEN,
	  ISNULL(C.classificationName,N'متعدد') 'classificationNameAr',
	  ISNULL(S.segmentName,N'متعدد') 'segmentNameAr',
	  ISNULL(cat.categoryName,N'متعدد') 'categoryNameAr',
	  ISNULL(PU.packUseName,N'الكل') 'packUseAr' from reportSets
	 Inner join surveysReports on surveysReports.surveyReportId = reportsets.surveyReportId
	 inner join reports on surveysReports.reportId = reports.reportId
	 left Join classifications as C	 On C.classificationId = reportSets.classificationId
	 left join segments as S On S.segmentId = reportSets.segmentId
	 left join categories as cat on cat.categoryId = reportSets.categoryId
	 left join packUses as PU on PU.packUseId = reportSets.packUseId
	 where reportSets.campaignId = @campaignId
	 and reportSets.isActive =1 
	 order by reportSetId desc

GO

