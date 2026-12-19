


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Outlets_SelectAll]
@cityId		int,
@regionId	int,
@districtId	int
--@chainType	varchar(MAX)
AS
BEGIN
SELECT        outlets.outletId, outlets.outletName, outlets.outletName  'outletNameEN' ,chainId
FROM            outlets INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId
WHERE        (outlets.isActive = 1) AND
(@cityId=-99 OR regions.cityId=@cityId) AND
(@regionId=-99 OR regions.regionId=@regionId) AND
(@districtId=-99 OR districts.districtId=@districtId) 
END

GO

