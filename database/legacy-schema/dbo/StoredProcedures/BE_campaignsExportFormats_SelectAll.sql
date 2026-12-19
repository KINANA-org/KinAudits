






Create PROCEDURE [dbo].[BE_campaignsExportFormats_SelectAll]
@campaignId bigInt
AS
	SET NOCOUNT ON;
SELECT * From campaignsExportFormats 
where campaignId = @campaignId

GO

