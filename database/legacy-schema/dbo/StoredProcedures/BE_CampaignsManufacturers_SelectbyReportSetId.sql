






CREATE PROCEDURE [dbo].[BE_CampaignsManufacturers_SelectbyReportSetId]
@reportSetId bigInt
AS
	SET NOCOUNT ON;
SELECT      DISTINCT  campaignsManufacturers.*,manufacturers.manufacturerName
FROM            campaignsManufacturers
			inner join manufacturers on manufacturers.manufacturerId = campaignsManufacturers.manufacturerId
			Inner join campaignsManufacturersQuestions
			On campaignsManufacturersQuestions.campaignManufacturerId = campaignsManufacturers.campaignManufacturerId
WHERE campaignsManufacturersQuestions.reportSetId = @reportSetId

GO

