



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_VisitLog_Detail]
@campaignId			int,
@cityId				int,
@regionId			int,
@districtId			int,
@chainId			int,
@outletTypeId		int,
@outletId			int,
@startDate			DateTime,
@endDate			DateTime
AS
BEGIN

SELECT        visits.visitId, visits.employeeId, employees.employeeName, visitDetails.startTime, visitDetails.endTime, visitDetails.statusId, visits.assignedDate, cities.cityId, 
                         ISNULL(NULLIF (CAST(cities.cityNameEN AS nvarchar), ''), cities.cityName) AS cityName, regions.regionId, ISNULL(NULLIF (CAST(regions.regionNameEN AS nvarchar), ''), regions.regionNameEN) 
                         AS regionName, districts.districtId, ISNULL(NULLIF (CAST(districts.districtNameEN AS nvarchar), ''), districts.districtName) AS districtName, outlets.outletId, 
                         ISNULL(NULLIF (CAST(outlets.outletNameEN AS nvarchar), ''), outlets.outletName) AS outletName, outlets.outletAddress, chains.chainId, ISNULL(NULLIF (CAST(chains.chainNameEN AS nvarchar), ''), 
                         chains.chainName) AS chainName, outletTypes.outletTypeId, ISNULL(NULLIF (CAST(outletTypes.outletTypeNameEN AS nvarchar), ''), outletTypes.outletTypeName) AS outletTypeName
FROM            chains RIGHT OUTER JOIN
                         visits INNER JOIN
                         employees ON visits.employeeId = employees.employeeId INNER JOIN
                         outlets INNER JOIN
                         regions INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         districts ON regions.regionId = districts.regionId ON outlets.districtId = districts.districtId ON visits.outletId = outlets.outletId RIGHT OUTER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId ON chains.chainId = outlets.chainId LEFT OUTER JOIN
                         campaigns INNER JOIN
                         campaignsVisits ON campaigns.campaignId = campaignsVisits.campaignId ON visits.visitId = campaignsVisits.visitId LEFT OUTER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId


						 Where
(visitDetails.statusId=3) And
(@campaignId=-99 OR campaigns.campaignId=@campaignId) And
(@cityId=-99 OR cities.cityId=@cityId) AND
(@regionId=-99 OR regions.regionId=@regionId) AND
(@districtId=-99 OR districts.districtId=@districtId) AND
(@outletTypeId=-99 OR outlets.outletTypeId=@outletTypeId) AND
(@OutletID = - 99 OR outlets.outletId = @OutletID) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09/09/1900' OR visitDetails.endTime<=@endDate)


END

GO

