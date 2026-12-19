




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Manufacturer_Cooler_Count_Chart]
@campaignId					int,
@manufacturerId			    varchar(Max)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@fromScheduleId			bigint
,@toScheduleId				bigint
,@fromPeriodId			int
,@toPeriodId				int
,@startDate				DateTime
,@endDate				DateTime
AS
BEGIN
SELECT DISTINCT 
MR.manufacturerId,ISNULL(NULLIF(CAST(MR.manufacturerNameEN as nvarchar),''), MR.manufacturerName) as manufacturerName, 
VS.scheduleId, 
OU.outletId,ISNULL(NULLIF(CAST(OU.outletNameEN as nvarchar),''), OU.outletName) as outletName,
ISNULL((SELECT COUNT(DISTINCT visits.outletId) AS Expr1 FROM manufacturersSurveys INNER JOIN manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN visits ON manufacturersSurveys.visitId = visits.visitId
WHERE (manufacturersQuestions.manufacturerId = MR.manufacturerId) AND (manufacturersSurveys.isCoolerAnswer = 1) AND (visits.outletId = OU.outletId) AND (visits.scheduleId = VS.scheduleId)),0) AS CoolerCount,
OU.districtId,ISNULL(NULLIF(CAST( districts.districtNameEN as nvarchar),''), districts.districtName) as districtName, 
districts.regionId, ISNULL(NULLIF(CAST(regions.regionNameEN as nvarchar),''), regions.regionName) as regionName, 
regions.cityId, ISNULL(NULLIF(CAST(cities.cityNameEN as nvarchar),''), cities.cityName) as cityName, 
monthes.monthNameEN as monthName, schedules.year, 
periods.periodId, periods.periodNameEN, 
campaigns.campaignId
FROM            manufacturersSurveys AS MS INNER JOIN
                         manufacturersQuestions AS MQ ON MS.surveyQuestionId = MQ.surveyQuestionId INNER JOIN
                         manufacturers AS MR ON MQ.manufacturerId = MR.manufacturerId INNER JOIN
                         visits AS VS ON MS.visitId = VS.visitId INNER JOIN
                         visitDetails ON VS.visitId = visitDetails.visitId INNER JOIN
                         outlets AS OU ON VS.outletId = OU.outletId INNER JOIN
                         districts ON OU.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON VS.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
						 campaignsManufacturers ON MR.manufacturerId = campaignsManufacturers.manufacturerId Inner Join
                         campaigns ON campaignsManufacturers.campaignId = campaigns.campaignId
                          LEFT OUTER JOIN
                         periods ON campaigns.campaignId = periods.campaignId and periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
						 WHERE
(@campaignId=-99 Or campaignsManufacturers.campaignId=@campaignId) AND
(@manufacturerId = '-99' OR MQ.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@OutletID = -99 OR VS.outletId = @OutletID)AND 
(@districtId = -99 OR OU.districtId = @districtId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09/09/1900' OR visitDetails.endTime<=@endDate)	
AND
(@fromScheduleId=-99 Or VS.scheduleId >= @fromScheduleID) AND 
(@toScheduleId=-99   OR VS.scheduleId <= @toScheduleID) AND 
((@chainId = -99 OR OU.chainId = @chainId) OR (@chainId = -88 AND OU.chainId IS NOT NULL) OR (@chainId = -77 AND OU.chainId IS NULL)) AND
(@outletTypeId = -99 OR OU.outletTypeId = @outletTypeId)
END

GO

