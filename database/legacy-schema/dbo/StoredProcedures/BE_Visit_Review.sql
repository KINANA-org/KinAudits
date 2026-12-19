






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Visit_Review]

@dateFrom Datetime = null,
@dateTo Datetime = null,
@cityId bigint = -1,
@regionId bigint = -1,
@districtId bigint = -1,
@employeeId bigint =-1,
@StatusId bigint =-1,
@outletName nvarchar(255) = null,
@outletTypeId bigint = -1,
@chainId bigint =-1,
@dealId bigInt = -1,
@campaignId bigInt =-1

AS
BEGIN
	SET NOCOUNT ON;
SELECT     DISTINCT   visits.visitId, visits.employeeId, visits.scheduleId, visits.outletId, visits.visitFreqNo, visits.assignedDate, visits.isActive, outlets.outletName, outlets.districtId, districts.districtName, outletTypes.outletTypeName, 
                         chains.chainId, chains.chainName, outletTypes.outletTypeId, outlets.outletAddress, visitDetails.startTime, visitDetails.endTime, cities.cityId, cities.cityName, regions.regionId, regions.regionName, 
                         employees.employeeName, statuses.statusName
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
WHERE  (@cityId = - 1 OR cities.cityId = @cityId)
AND (@regionId = - 1 OR regions.regionId = @regionId)
AND (@districtId = - 1 OR outlets.districtId = @districtId)  
AND (@employeeId = - 1 OR visits.employeeId = @employeeId) 
AND(@StatusId = - 1 OR visitDetails.statusId = @StatusId) 
AND(@outletTypeId = - 1 OR outlets.outletTypeId = @outletTypeId)
AND(@chainId = - 1 OR chains.chainId = @chainId)
AND( (CAST(visitDetails.endTime AS date) >= @dateFrom and CAST(visitDetails.endTime AS date)<=@dateTo ) OR (CAST(visitDetails.endTime AS date) >= @dateFrom and @dateTo is null) OR (CAST(visitDetails.endTime AS date) <= @dateTo and @dateFrom is null) OR (@dateFrom is null and @dateTo is null) )
AND (@outletName IS NULL OR outlets.outletName LIKE '%' + @outletName + '%' OR @outletName IS NULL OR outlets.outletNameEN LIKE '%' + @outletName + '%')
AND visits.isActive = 1
AND (CV.campaignId = @campaignId   OR @campaignId =-1)
AND (d.dealId = @dealId OR @dealId =-1)
                      

END

GO

