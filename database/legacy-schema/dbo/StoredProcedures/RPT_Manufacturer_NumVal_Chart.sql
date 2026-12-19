




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Manufacturer_NumVal_Chart]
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
,@questionId				int
AS
BEGIN
SELECT        manufacturersQuestions.manufacturerId, manufacturersSurveys.answer,
			  ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName,
              visitDetails.statusId, 
			  ISNULL(NULLIF(outlets.outletNameEN,'') ,outlets.outletName) as outletName, 
			  visitDetails.endTime, 
			  visits.scheduleId, 
			  outlets.outletId, 
			  ISNULL(NULLIF(districts.districtName,''),districts.districtName) as districtName ,
              ISNULL(NULLIF(regions.regionNameEN,''),regions.regionName) as regionName,
			  ISNULL(NULLIF(cities.cityNameEN,''),cities.cityName) as cityName,
			  ISNULL(NULLIF(monthes.monthNameEN,''),monthes.monthName) as monthName,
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
(manufacturersQuestions.questionId = @QuestionID) AND 
(@OutletID = -99 OR visits.outletId = @OutletID) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@cityId = -99 OR regions.cityId = @cityId) AND 
(questions.questionTypeId = 4 OR questions.questionTypeId = 3) AND
(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId)
AND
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
,periods.periodId,periods.periodNameEN

END

GO

