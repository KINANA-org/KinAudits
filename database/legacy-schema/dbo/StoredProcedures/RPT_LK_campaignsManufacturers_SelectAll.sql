


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_campaignsManufacturers_SelectAll] 

@campaignId			int

AS
BEGIN

SELECT DISTINCT manufacturers.manufacturerId, manufacturers.manufacturerName, manufacturers.manufacturerNameEN
FROM            campaignsManufacturers INNER JOIN
                         manufacturers ON campaignsManufacturers.manufacturerId = manufacturers.manufacturerId
WHERE        (campaignsManufacturers.campaignId = @campaignId)
END

GO

