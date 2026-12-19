




CREATE PROCEDURE [dbo].[RPT_Manufacture_MultipleChoice_Detail]
@campaignId					int,
@manufacturerId			    varchar(MAX)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@fromScheduleId			bigint
,@toScheduleId				bigint
,@answer					nvarchar(255)
,@questionId				int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN

SELECT       ISNULL(NULLIF(Cast(cities.cityNameEn as nvarchar),''),cities.cityName) as cityName,
			ISNULL(NULLIF(Cast(regions.regionNameEn as nvarchar),''),regions.regionName) as regionName,
			ISNULL(NULLIF(Cast(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName,
			ISNULL(NullIF(Cast(outlets.outletNameEN as nvarchar),''),outlets.outletName) as outletName,
			questions.questionTextEN,
			manufacturersQuestions.manufacturerId, 
			ISNULL(NULLIF(Cast(manufacturers.manufacturerNameEN as nvarchar),''),manufacturers.manufacturerName) as manufacturerName, 
			COUNT(manufacturersSurveys.answer) AS Expr1, 
			SC1.scheduleId, visitDetails.endTime,
            ISNULL(NULLIF(Cast(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName, 
			SC1.year,manufacturersSurveys.answer,
									 (
						 SELECT        COUNT(outlets.outletId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND ((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL))
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId) AND
						  (@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) AND 
						 (@toScheduleId=-99 OR SC1.scheduleId <= @toScheduleId) AND 
						 (@fromPeriodId=-99 Or periods.periodId>=@fromPeriodId) AND
						 (@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
						 (@startDate='09/09/1900' OR VisitDetails.endTime>=@startDate) AND
						 (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate)
						 and (visitDetails.statusId=3)
						 ) as OutletCount,periods.periodId,periods.periodNameEn
FROM            manufacturersSurveys INNER JOIN
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
						 campaignsManufacturers On manufacturers.manufacturerId=campaignsManufacturers.manufacturerId  Inner Join
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
						 visitDetails ON visitDetails.visitId=visits.visitId Inner Join
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules SC1 ON visits.scheduleId = SC1.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON SC1.monthNo = monthes.monthNo Inner Join
						 campaigns On campaigns.campaignId=campaignsManufacturers.campaignId  LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
WHERE					(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId) AND
						(questions.questionTypeId = 1) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND 
						 ((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND 
						 (@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) AND 
						 (@toScheduleId=-99 OR SC1.scheduleId <= @toScheduleId) AND 
						 (@fromPeriodId=-99 Or periods.periodId>=@fromPeriodId) AND
						 (@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
						 (@startDate='09/09/1900' OR VisitDetails.endTime>=@startDate) AND
						 (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
                         (@Answer='-99' OR manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY manufacturersQuestions.manufacturerId, manufacturers.manufacturerName,manufacturers.manufacturerNameEN, SC1.scheduleId, monthes.monthName,monthes.monthNameEN, SC1.year,manufacturersSurveys.answer ,periods.periodId,periods.periodNameEn,
cities.cityNameEn,cities.cityName,
regions.regionNameEn,regions.regionName,
districts.districtNameEn,districts.districtName,
outlets.outletNameEN,outlets.outletName,questions.questionTextEN,visitDetails.endTime
HAVING        (@manufacturerID = '-99') OR
                         (manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

