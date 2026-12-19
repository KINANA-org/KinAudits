


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_campaignsBrands_SelectAll] 

@campaignId			int,
@manufacturerId		int

AS
BEGIN

SELECT DISTINCT brands.brandId, brands.brandName, brands.brandNameEN
FROM            campaignsBrands INNER JOIN
                         brands ON campaignsBrands.brandId = brands.brandId
WHERE        (brands.isActive = 1) AND (campaignsBrands.campaignId = @campaignId) AND (brands.manufacturerId = @manufacturerId)
END

GO

