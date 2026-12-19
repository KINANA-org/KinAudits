






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Visit_GetVisitDetails]

@visitId bigInt

AS
BEGIN
	SET NOCOUNT ON;
SELECT     DISTINCT   visits.visitId, visits.employeeId, visits.scheduleId, visits.outletId, visits.visitFreqNo, visits.assignedDate, visits.isActive, outlets.outletName, outlets.districtId, districts.districtName, outletTypes.outletTypeName, 
                         chains.chainId, chains.chainName, outletTypes.outletTypeId, outlets.outletAddress, visitDetails.startTime, visitDetails.endTime, cities.cityId, cities.cityName, regions.regionId, regions.regionName, 
                         employees.employeeName, statuses.statusName,statuses.statusId,visitDetails.startLatitude,visitDetails.startLongitude,visitDetails.endLatitude,visitDetails.endLongitude
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId left JOIN
                         chains ON outlets.chainId = chains.chainId   INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         employees ON visits.employeeId = employees.employeeId INNER JOIN
                         statuses ON statuses.statusId = visitDetails.statusId and statuses.statusTypeId =1
						 Inner JOIN campaignsVisits as CV
						 On CV.visitId = visits.visitId
						 Inner join campaigns as C
						 On C.campaignId = CV.campaignId
						 Inner join deals as d
						 On c.dealId = d.dealId
WHERE  visits.visitId = @visitId
                      

END

GO

