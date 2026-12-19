




CREATE PROCEDURE [dbo].[RPT_Manufacture_YesNo_Detail]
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
,@answer					nvarchar(50)
,@questionId				int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN

SELECT        manQ.questionId, 
			  manQ.manufacturerId, 
			  manufacturersSurveys.answerEN as answer, 
			  ISNULL(NULLIF(CAST(manufacturers.manufacturerNameEN as nvarchar),''),manufacturers.manufacturerName) as manufacturerName, 
			  questions.questionId AS Expr1, visitDetails.endTime,
			  VS.scheduleId, 
			  ISNULL(NULLIF(CAST(monthes.monthNameEn as nvarchar),''),monthes.monthName) as monthName,
			  ISNULL(NULLIF(CAST(cities.cityNameEN as nvarchar),''),cities.cityName) as cityName,
			  ISNULL(NULLIF(CAST(regions.regionNameEN as nvarchar),''),regions.regionName) as regionName,
			  ISNULL(NULLIF(CAST(districts.districtNameEN as nvarchar),''),districts.districtName) as districtName,
			  ISNULL(NULLIF(CAST(outlets_1.outletNameEN as nvarchar),''),outlets_1.outletName) as outletName,
			  SC1.year,COUNT(manufacturersSurveys.answer) AS Answer,periods.periodId,periods.periodNameEN,
			  (SELECT COUNT(visits.visitId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         manufacturersSurveys ON visits.visitId = manufacturersSurveys.visitId INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId Inner Join
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
						 campaignsManufacturers On campaignsManufacturersQuestions.surveyQuestionId=manufacturersQuestions.surveyQuestionId  Inner Join
						 campaigns On campaigns.campaignId=campaignsManufacturers.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
						 						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId)
						 and (visitDetails.statusId=3)
						  And manufacturersQuestions.manufacturerId=manQ.manufacturerId
						  and manufacturersQuestions.questionId=@QuestionId AND
						  ((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL))
						 ) as OutletCount

FROM            manufacturersSurveys INNER JOIN
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
                         manufacturersQuestions manQ ON manufacturersSurveys.surveyQuestionId = manQ.surveyQuestionId INNER JOIN
                         manufacturers ON manQ.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         campaignsManufacturers On campaignsManufacturersQuestions.surveyQuestionId=manQ.surveyQuestionId  Inner Join
						 visits VS ON manufacturersSurveys.visitId = VS.visitId INNER JOIN
                         visitDetails ON VS.visitId = visitDetails.visitId INNER JOIN
                         questions ON manQ.questionId = questions.questionId INNER JOIN
                         outlets as outlets_1 ON VS.outletId = outlets_1.outletId INNER JOIN
                         districts ON outlets_1.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules SC1 ON VS.scheduleId = SC1.scheduleId Inner Join
						 monthes On SC1.monthNo=monthes.monthNo Inner Join
						 campaigns On campaigns.campaignId=campaignsManufacturers.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
WHERE        
(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId) AND
(visitDetails.statusId = 3) AND
        (questions.questionTypeId = 2) AND (@OutletID = -99 OR
                         outlets_1.outletId = @OutletID) AND 
((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL)) AND
(@outletTypeId = -99 OR
                         outlets_1.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets_1.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) 
                         --(manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
AND        (@manufacturerID = '-99' OR manQ.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
AND (questions.questionId=@QuestionId ) and (answer=@Answer)
-------------------------------------------------------Periods 14-04-2017
AND (@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) 
AND (@toScheduleId=-99   OR SC1.scheduleId <= @toScheduleId) 
AND
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)	 
-------------------------------------------------------Periods 14-04-2017

GROUP BY 
manQ.questionId, 
manQ.manufacturerId, 
manufacturers.manufacturerNameEN,
manufacturers.manufacturerName,
questions.questionId,  
VS.scheduleId, 
monthes.monthNameEn,
monthes.monthName,
SC1.year,
SC1.scheduleId
,periods.periodId,periods.periodNameEN,outlets_1.chainId
,cities.cityName,cities.cityNameEN
,regions.regionName,regionNameEN,districtName,districtNameEN,outletName,outletNameEN,manufacturersSurveys.answerEN,visitDetails.endTime
END

GO

