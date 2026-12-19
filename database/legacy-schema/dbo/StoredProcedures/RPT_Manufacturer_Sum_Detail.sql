




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Manufacturer_Sum_Detail]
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
,@questionId				varchar(Max)
AS
BEGIN
SELECT        visits.visitId, manufacturersQuestions.manufacturerId,questions.questionTextEN, Sum(Convert(int,manufacturersSurveys.answer)) as answer,
			  ISNULL(NULLIF(CAST(manufacturers.manufacturerNameEN as nvarchar),''),manufacturers.manufacturerName) as manufacturerName,
              visitDetails.statusId, 
			  ISNULL(NULLIF(Cast(outlets.outletNameEN as nvarchar),'') ,outlets.outletName) as outletName, 
			  visitDetails.endTime, 
			  visits.scheduleId, 
			  outlets.outletId, 
			  ISNULL(NULLIF(CAST(districts.districtName as nvarchar),''),districts.districtName) as districtName ,
              ISNULL(NULLIF(CAST(regions.regionNameEN as nvarchar),''),regions.regionName) as regionName,
			  ISNULL(NULLIF(CAST(cities.cityNameEN as nvarchar),''),cities.cityName) as cityName,
			  ISNULL(NULLIF(CAST(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName,
			  schedules.year,periods.periodId,periods.periodNameEN
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions on manufacturersQuestions.surveyQuestionId=manufacturersSurveys.surveyQuestionId  Inner join
						campaignsManufacturersQuestions ON manufacturersQuestions.surveyQuestionId = campaignsManufacturersQuestions.surveyQuestionId INNER JOIN
						 manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER Join
						 campaignsManufacturers On manufacturers.manufacturerId=campaignsManufacturers.manufacturerId  Inner Join
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId Inner Join
						 monthes On schedules.monthNo=monthes.monthNo Inner Join
						 outlets as outlets_1 ON visits.outletId = outlets_1.outletId INNER JOIN
						 						 campaigns On campaigns.campaignId=campaignsManufacturers.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime

--
WHERE
(@campaignId=-99 Or campaignsManufacturers.campaignId=@campaignId) AND
(@manufacturerId = '-99' OR manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(manufacturersQuestions.questionId IN (SELECT Value FROM rpt_FnSplit(@questionId))) AND 
(@OutletID = -99 OR visits.outletId = @OutletID) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@cityId = -99 OR regions.cityId = @cityId) AND 
(questions.questionTypeId = 4 OR questions.questionTypeId = 3) AND
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)	
AND
(@fromScheduleId=-99 Or visits.scheduleId >= @fromScheduleID) AND 
(@toScheduleId=-99   OR visits.scheduleId <= @toScheduleID) AND 
((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL)) AND
(@outletTypeId = -99 OR outlets_1.outletTypeId = @outletTypeId)
GROUP BY 
manufacturersSurveys.answer, 
manufacturersQuestions.manufacturerId, 
visits.scheduleId, 
CONVERT(int, manufacturersSurveys.answer), 
monthes.monthName,monthes.monthNameEN,
schedules.year, 
manufacturers.manufacturerName,
manufacturers.manufacturerNameEN,
manufacturersQuestions.questionId,
visitDetails.statusId,
outlets.outletName,
outlets.outletNameEN, 
visitDetails.endTime,
outlets.outletId ,
districts.districtName,
districts.districtNameEN,
regions.regionName,
regions.regionNameEN,
cities.cityName,
cities.cityNameEN
,periods.periodId,periods.periodNameEN,visits.visitId,questions.questionTextEN

END

GO

