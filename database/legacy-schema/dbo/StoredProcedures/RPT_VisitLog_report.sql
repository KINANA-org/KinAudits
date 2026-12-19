




CREATE PROCEDURE [dbo].[RPT_VisitLog_report] 

@OutletID					Int,
@FromDate					DateTime,
@EndDate					DateTime,
@outletTypeId				Int,
@outletChainId				Int,
@cityId						Int,
@regionId					Int,
@districtId					Int
AS
BEGIN



SELECT 
visitId,employeeName, monthNo, year, outletName, chainName, districtName, regionName, cityName, outletAddress, outletTypeName, outletTelNo, contactPerson, assignedDate, endTime, outletId, chainId, outletTypeId
FROM            RPT_VisitLog_vw

WHERE        

(@OutletID = -99 or outletId=@OutletID)
AND 
(endTime >= @FromDate and endTime <=@EndDate) 
AND 
(@outletTypeId = -99 OR outletTypeId = @outletTypeId)
AND
(@outletChainId = -99 OR chainId = @outletChainId) 
AND 
(@cityId= -99 OR cityId=@cityId )
AND
(@regionId= -99 OR regionId=@regionId)
AND
(@districtId= -99 or districtId=@districtId )


END

GO

