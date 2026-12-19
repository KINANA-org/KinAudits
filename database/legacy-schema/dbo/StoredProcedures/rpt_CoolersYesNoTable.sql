


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_CoolersYesNoTable]
@manufacturerId			    varchar(MAX)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@StartscheduleId			bigint
,@EndscheduleId				bigint
,@QuestionId				int
,@Answer1					nvarchar(500)
,@Answer2					nvarchar(500)
AS
BEGIN

SELECT        coolersQuestions_1.manufacturerId, manufacturers.manufacturerName, schedules.scheduleId, monthes.monthName, schedules.year, 
                         COUNT(coolersSurveys_1.answer) AS Answer1,
                             (SELECT        COUNT(coolersSurveys.answer) AS Expr1
                                FROM            coolersSurveys INNER JOIN
                                                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId INNER JOIN
                                                         visits ON coolersSurveys.visitId = visits.visitId
                                WHERE        (coolersQuestions.questionId = @QuestionId) AND (visits.scheduleId >= @StartscheduleId) AND (visits.scheduleId <= @EndscheduleId) AND 
                                                         (coolersSurveys.answer = @Answer2)) AS Answer2, districts.districtName, regions.regionName, cities.cityName
FROM            coolersSurveys AS coolersSurveys_1 INNER JOIN
                         coolersQuestions AS coolersQuestions_1 ON coolersSurveys_1.surveyQuestionId = coolersQuestions_1.surveyQuestionId INNER JOIN
                         manufacturers ON coolersQuestions_1.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON coolersQuestions_1.questionId = questions.questionId INNER JOIN
                         visits AS visits_1 ON coolersSurveys_1.visitId = visits_1.visitId INNER JOIN
                         outlets ON visits_1.outletId = outlets.outletId INNER JOIN
                         schedules ON visits_1.scheduleId = schedules.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         cities AS cities_1 ON regions.cityId = cities_1.cityId
WHERE        
(@manufacturerId='0' OR manufacturers.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID))) AND
(questions.questionTypeId = 2) AND 
(coolersSurveys_1.answer = @Answer1) and 
schedules.scheduleId=1 and questions.questionId=@QuestionId
AND (@outletId= -99 OR outlets.outletId=@outletId)
AND (@chainId = -99 OR outlets.chainId=@chainId)
AND (@outletTypeId = -99 OR outlets.outletTypeId=@outletTypeId)
AND (@districtId= -99 OR outlets.districtId=@districtId)
AND (@regionId= -99 OR districts.regionId=@regionId)
AND (@cityId= -99 OR regions.cityId=@cityId)
AND ( schedules.scheduleId>=@StartscheduleId and schedules.scheduleId<=@EndscheduleId)
AND (questions.questionId=@QuestionId)
GROUP BY coolersQuestions_1.manufacturerId, manufacturers.manufacturerName, schedules.scheduleId, monthes.monthName, schedules.year, districts.districtName, regions.regionName, cities.cityName

END

GO

