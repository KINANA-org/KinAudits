






Create PROCEDURE [dbo].[BE_campaignsExportFormats_Delete]
@campaignId bigInt
AS
	SET NOCOUNT ON;
delete From campaignsExportFormats 
where campaignId = @campaignId

GO

