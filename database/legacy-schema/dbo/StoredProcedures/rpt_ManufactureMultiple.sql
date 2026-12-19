



CREATE PROCEDURE [dbo].[rpt_ManufactureMultiple]
@manufacturerId			    varchar(MAX)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@StartscheduleId			bigint
,@EndscheduleId				bigint
,@Answer					nvarchar(255)
,@QuestionId				int
AS
BEGIN

SELECT        
			manufacturersQuestions.manufacturerId, 
			ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName, 
			COUNT(manufacturersSurveys.answer) AS Expr1, 
			schedules.scheduleId, 
            ISNULL(NULLIF(monthes.monthNameEN,''),monthes.monthName) as monthName, 
			schedules.year,manufacturersSurveys.answer
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
WHERE        (questions.questionTypeId = 1) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (schedules.scheduleId >= @StartscheduleId) AND (schedules.scheduleId <= @EndscheduleId) AND 
                         (@Answer='-99' OR manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY manufacturersQuestions.manufacturerId, manufacturers.manufacturerName,manufacturers.manufacturerNameEN, schedules.scheduleId, monthes.monthName,monthes.monthNameEN, schedules.year,manufacturersSurveys.answer 
HAVING        (@manufacturerID = '-99') OR
                         (manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

