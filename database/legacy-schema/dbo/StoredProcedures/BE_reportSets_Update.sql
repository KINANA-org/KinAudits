






CREATE PROCEDURE [dbo].[BE_reportSets_Update]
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
	  @HeaderGroupedBy int,
	  @reportSetId bigint
AS
	SET NOCOUNT ON;

		if   
	( SELECT COUNT(R.reportSetId) from reportSets as R
	WHERE R.reportSetName= @reportSetName
	and R.campaignId = @campaignId
	and R.reportSetId !=@reportSetId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(R.reportSetId) from reportSets as R
	WHERE R.reportSetNameEn= @reportSetNameEn
	and R.campaignId = @campaignId
	and R.reportSetId !=@reportSetId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
	Update   reportSets
	  SEt 
	  [surveyReportId] =( SELECT surveysReports.surveyReportId from surveysReports 
	where surveysReports.surveyId = @surveyId 
	and surveysReports.reportId = @reportId)
      ,[campaignId]= @campaignId
      ,[reportSetName] = @reportSetName
      ,[reportSetNameEN] = @reportSetNameEN
      ,[calculationMethodId] = @calculationMethodId
      ,[outletId]=@outletId
      ,[outletTypeId]=@outletTypeId
      ,[chainId]= @chainId
      ,[industryId]=@industryId
      ,[segmentId]=@segmentId
      ,[classificationId] = @classificationId
	  ,[packUseId] = @PackUseId
      ,[categoryId] = @categoryId
      ,[answer]=@answer 
      ,[presentationFormId] = @presentationFormId
      ,[surveyId] = @surveyId
	  ,[groupedBy] =@groupedBy
	  ,[headerGroupedBy]=@HeaderGroupedBy
      ,[isPublished] =@isPublished
      ,[publishNotes] = @publishNotes
      ,[headerNotes] = @headerNotes
      ,[isActive] = @isActive
      ,[remarks] = @remarks


	  WHERE reportSetId = @reportSetId

GO

