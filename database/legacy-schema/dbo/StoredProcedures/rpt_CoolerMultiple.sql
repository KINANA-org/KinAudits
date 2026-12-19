


CREATE PROCEDURE [dbo].[rpt_CoolerMultiple]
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

SELECT        coolersQuestions.manufacturerId, manufacturers.manufacturerName, COUNT(coolersSurveys.answer) AS Expr1, schedules.scheduleId, 
                         monthes.monthName, schedules.year,coolersSurveys.answer
FROM            coolersSurveys INNER JOIN
                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON coolersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON coolersQuestions.questionId = questions.questionId INNER JOIN
                         visits ON coolersSurveys.visitId = visits.visitId INNER JOIN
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
                         (@Answer='-99' OR coolersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY coolersQuestions.manufacturerId, manufacturers.manufacturerName, schedules.scheduleId, monthes.monthName, schedules.year,coolersSurveys.answer 
HAVING        (@manufacturerID = '-99') OR
                         (coolersQuestions.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

