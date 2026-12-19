






CREATE PROCEDURE [dbo].[BE_campaignsExportFormats_Insert]
@campaignId bigInt,
@formatId int,
@isPublished bit
AS
	SET NOCOUNT ON;
Insert Into campaignsExportFormats([campaignId],[exportFormatId],[isPublished])
Values (@campaignId,@formatId,@isPublished)

GO

