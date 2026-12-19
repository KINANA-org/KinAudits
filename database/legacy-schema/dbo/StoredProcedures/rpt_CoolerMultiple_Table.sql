


CREATE PROCEDURE [dbo].[rpt_CoolerMultiple_Table]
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
	coolersSurveys.coolerId,
	coolersQuestions.questionId, 
	coolersQuestions.manufacturerId, 
	coolersSurveys.answer, 
	ISNULL(NULLIF(manufacturers.manufacturerNameEn,''),manufacturers.manufacturerName) as manufacturerName, 
	visitDetails.statusId, 
	ISNULL(NULLIF(outlets.outletNameEn,''),outlets.outletName) outletName, 
    visitDetails.endTime, 
	visits.scheduleId, 
	outlets.outletId, 
	ISNULL(NULLIF(districts.districtNameEn,''),districts.districtName) as districtName, 
	ISNULL(NULLIF(regions.regionNameEN,''),regions.regionName) AS regionName,
	ISNULL(NULLIF(cities.cityNameEN,''),cities.cityName) AS cityName
FROM            coolersSurveys INNER JOIN
                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON coolersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         visits ON coolersSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         questions ON coolersQuestions.questionId = questions.questionId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId

WHERE        
(visitDetails.statusId = 3) AND
(questions.questionTypeId = 1) AND 
(@OutletID = -99 OR outlets.outletId = @OutletID) AND 
(@chainId = -99 OR outlets.chainId = @chainId) AND 
(@outletTypeId = -99 OR outlets.outletTypeId = @outletTypeId) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
(@regionId = -99 OR regions.regionId = @regionId) AND 
(@cityId = -99 OR regions.cityId = @cityId) AND 
(schedules.scheduleId >= @StartscheduleId) AND (schedules.scheduleId <= @EndscheduleId) AND 
(@Answer='-99' OR coolersSurveys.answer = @Answer) AND 
(questions.questionId = @QuestionId) AND        
(@manufacturerID = '-99' OR coolersQuestions.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID))) AND 
(questions.questionId=@QuestionId )
ORDER BY coolersQuestions.questionId, coolersQuestions.manufacturerId, visits.scheduleId						 
END

GO

