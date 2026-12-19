







CREATE PROCEDURE [dbo].[BE_Campaign_Insert]

	@campaignName nvarchar(255),
	@campaignNameEn varchar(255),
	@dealId bigINt,
	@reportScopeId  int,
	@isPublished bit,
	@publishNotes nvarchar(255),
	@isConfigured bit,
	@isActive bit,
	@remarks nvarchar(255)

	AS
BEGIN
	
	SET NOCOUNT ON;
	if   
	( SELECT COUNT(c.campaignId) from campaigns as c
	WHERE c.campaignName= @campaignName
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.campaignId) from campaigns as c
	WHERE  c.campaignNameEN = @campaignNameEn
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
	Insert Into campaigns
	  ([campaignName]
      ,[campaignNameEN]
      ,[dealId]
      ,[reportScopeId]
      ,[isPublished]
      ,[publishNotes]
      ,[isConfigured]
      ,[isActive]
      ,[remarks])
	Values (
	   @campaignName,
	   @campaignNameEn,
	   @dealId,
	   @reportScopeId,
	   @isPublished,
	   @publishNotes,
	   @isConfigured,
	   @isActive,
	   @remarks
	)

	SELECT * From campaigns WHERE campaignId = SCOPE_IDENTITY()

   
END

GO

