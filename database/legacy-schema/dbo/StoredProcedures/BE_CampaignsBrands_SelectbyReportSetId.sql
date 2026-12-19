






CREATE PROCEDURE [dbo].[BE_CampaignsBrands_SelectbyReportSetId]
@reportSetId bigInt
AS
	SET NOCOUNT ON;
SELECT     DISTINCT   campaignsBrands.*,brands.brandName
FROM            campaignsBrands
			inner join brands on brands.brandId = campaignsBrands.brandId
			Inner join campaignsBrandsQuestions
			On campaignsBrandsQuestions.campaignBrandId = campaignsBrands.campaignBrandId
WHERE campaignsBrandsQuestions.reportSetId = @reportSetId

GO

