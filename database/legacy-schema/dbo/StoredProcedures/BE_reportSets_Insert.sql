







CREATE PROCEDURE [dbo].[BE_reportSets_Insert]
 @campaignId bigINt
      ,@reportSetName nvarchar(255)
      ,@reportSetNameEN nvarchar(255)
	  ,@calculationMethodId int
      ,@outletId bigINt
      ,@outletTypeId int
      ,@chainId int
      ,@industryId bigINt
      ,@segmentId bigINt
      ,@classificationId bigINt
	  ,@PackUseId bigInt
      ,@categoryId bigINt
	  ,@reportId bigINt
      ,@answer nvarchar(255)
      ,@presentationFormId int
      ,@surveyId bigINt
      ,@isPublished bit
      ,@publishNotes nvarchar(255)
      ,@headerNotes nvarchar(255)
      ,@isActive bit
      ,@remarks nvarchar(255),
	  @groupedBy int,
	  @HeaderGroupedBy int
AS
	SET NOCOUNT ON;

	if   
	( SELECT COUNT(R.reportSetId) from reportSets as R
	WHERE R.reportSetName= @reportSetName
	and R.campaignId = @campaignId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(R.reportSetId) from reportSets as R
	WHERE R.reportSetNameEn= @reportSetNameEn
	and R.campaignId = @campaignId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
	Insert into reportSets(
	  [surveyReportId]
      ,[campaignId]
      ,[reportSetName]
      ,[reportSetNameEN]
      ,[calculationMethodId]
      ,[outletId]
      ,[outletTypeId]
      ,[chainId]
      ,[industryId]
      ,[segmentId]
      ,[classificationId]
	  ,[packUseId]
      ,[categoryId]
      ,[answer]
      ,[presentationFormId]
      ,[surveyId]
	  ,[groupedBy]
	  ,[headerGroupedBy]
      ,[isPublished]
      ,[publishNotes]
      ,[headerNotes]
      ,[isActive]
      ,[remarks]
	)


	SELECT surveysReports.surveyReportId, @campaignId,@reportSetName,
	@reportSetNameEN,@calculationMethodId,
	@outletId,@outletTypeId,@chainId,@industryId,
	@segmentId,@classificationId,@PackUseId,@categoryId,
	@answer,@presentationFormId,@surveyId,@groupedBy,@HeaderGroupedBy,@isPublished,@publishNotes,
	@headerNotes,@isActive,@remarks
	from surveysReports 
	where surveysReports.surveyId = @surveyId 
	and surveysReports.reportId = @reportId
	
	SELECT reportSets.*, reports.reportName from reportSets
	 Inner join surveysReports on surveysReports.surveyReportId = reportsets.surveyReportId
	 inner join reports on surveysReports.reportId = reports.reportId
	 where reportSets.reportSetId = SCOPE_IDENTITY()

GO

