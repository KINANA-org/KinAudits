


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_campaignsBrandsProducts_SelectAll] 

@campaignId			int,
@manufacturerId		int

AS
BEGIN

SELECT DISTINCT brands.brandId, brands.brandName, brands.brandNameEN
FROM            brands INNER JOIN
                         products ON brands.brandId = products.brandId INNER JOIN
                         campaignsProducts ON products.productId = campaignsProducts.productId
WHERE        (brands.isActive = 1) AND (brands.manufacturerId = @manufacturerId) AND (campaignsProducts.campaignId = @campaignId)
END

GO

