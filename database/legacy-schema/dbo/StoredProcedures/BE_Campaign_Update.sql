







CREATE PROCEDURE [dbo].[BE_Campaign_Update]
	
	@campaignName nvarchar(255),
	@campaignNameEn varchar(255),
	@reportScopeId  int,
	@isPublished bit,
	@publishNotes nvarchar(255),
	@isActive bit,
	@remarks nvarchar(255),
	@campaignId bigInt

	AS
BEGIN
	
	SET NOCOUNT ON;
		if   
	( SELECT COUNT(c.campaignId) from campaigns as c
	WHERE c.campaignName= @campaignName
	and c.campaignId != @campaignId
	) > 0
	THROW 50000,'THROW Arabic Duplicate Error ',1
	-- Check English Name Duplicates
Else If 
	( SELECT COUNT(c.campaignId) from campaigns as c
	WHERE  c.campaignNameEN = @campaignNameEn
	and c.campaignId != @campaignId
	) > 0
	THROW 60000,'THROW English Duplicate Error ',1

Else
	update   campaigns
	Set
	  [campaignName] = @campaignName
      ,[campaignNameEN] = @campaignNameEn
      ,[reportScopeId] =@reportScopeId
      ,[isPublished] = @isPublished 
      ,[publishNotes] = @publishNotes
      ,[isActive] = @isActive
      ,[remarks] = @remarks
	

	 WHERE campaignId = @campaignId

   
END

GO

