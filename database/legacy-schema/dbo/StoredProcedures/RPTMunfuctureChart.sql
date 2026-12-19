


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPTMunfuctureChart]
@OutletID			int,
@manufacturerID		varchar(MAX),
@QuestionID			int,
@districtId			int,
@regionId			int,
@cityId				int,
@StartScheduleID	bigint,
@EndScheduleID		bigint
AS
BEGIN
SELECT        manufacturersQuestions.questionId, manufacturersQuestions.manufacturerId, manufacturersSurveys.answer, 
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
			  schedules.year
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId Inner Join
						 monthes On schedules.monthNo=monthes.monthNo
WHERE        (@manufacturerID = '-99' OR
                         manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID))) AND (manufacturersQuestions.questionId = @QuestionID) AND (@OutletID = -99 OR
                         visits.outletId = @OutletID) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         districts.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (questions.questionTypeId = 4 OR
                         questions.questionTypeId = 3)
GROUP BY manufacturersSurveys.answer, manufacturersQuestions.manufacturerId, visits.scheduleId, CONVERT(int, manufacturersSurveys.answer), monthes.monthName,monthes.monthNameEN, 
                         schedules.year, manufacturers.manufacturerName,manufacturers.manufacturerNameEN,manufacturersQuestions.questionId,visitDetails.statusId,outlets.outletName,outlets.outletNameEN, visitDetails.endTime,outlets.outletId ,districts.districtName,districts.districtNameEN,regions.regionName,regions.regionNameEN,cities.cityName,cities.cityNameEN
HAVING        (visits.scheduleId >= @StartScheduleID) AND (visits.scheduleId <= @EndScheduleID)END

GO

