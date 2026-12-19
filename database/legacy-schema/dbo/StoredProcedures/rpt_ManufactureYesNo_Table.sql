



CREATE PROCEDURE [dbo].[rpt_ManufactureYesNo_Table]
@campaignId					int,
@manufacturerId			    varchar(Max)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@StartscheduleId			bigint
,@EndscheduleId				bigint
,@Answer					nvarchar(50)
,@QuestionId				int
AS
BEGIN

SELECT        manufacturersQuestions.questionId, 
			  manufacturersQuestions.manufacturerId, 
			  manufacturersSurveys.answer, 
			  ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName, 
              visitDetails.statusId, 
			  questions.questionId AS Expr1, 
			  ISNULL(NULLIF(outlets.outletNameEn,''),outlets.outletName) as outletName, 
			  visitDetails.endTime, 
			  visits.scheduleId, 
			  outlets.outletId, 
			  ISNULL(NULLIF(districts.districtNameEn,''),districts.districtName) as districtName,
              ISNULL(NULLIF(regions.regionNameEN,''),regions.regionName) as regionName, 
			  ISNULL(NULLIF(cities.cityNameEn,''),cities.cityName) as cityName,
			  ISNULL(NULLIF(monthes.monthNameEn,''),monthes.monthName) as monthName,
			  schedules.year
FROM            manufacturersSurveys INNER JOIN
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         campaignsManufacturers On campaignsManufacturersQuestions.surveyQuestionId=manufacturersQuestions.surveyQuestionId  Inner Join
						 visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId Inner Join
						 monthes On schedules.monthNo=monthes.monthNo
WHERE        
(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId) AND
(visitDetails.statusId = 3) AND
        (questions.questionTypeId = 2) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (schedules.scheduleId >= @StartscheduleId) AND (schedules.scheduleId <= @EndscheduleId)  
                         --(manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
AND        (@manufacturerID = '-99' OR manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
AND (questions.questionId=@QuestionId ) and (answer=@Answer)
						 
						 
						 
						 END

GO

