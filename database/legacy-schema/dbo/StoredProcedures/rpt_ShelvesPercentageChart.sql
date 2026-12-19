


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_ShelvesPercentageChart]
@manufacturerId			    varchar(MAX)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@StartscheduleId			bigint
,@EndscheduleId				bigint
AS
BEGIN

SELECT       
		V1.visitId , 
		V1.scheduleId, 
		schedules.monthNo, 
		ISNULL(NULLIF(monthes.monthNameEN,''),monthes.monthName) as monthName, 
		schedules.year, 
		CS1.coolerId, 
		CQ1.manufacturerId, 
		ISNULL(NULLIF(MF.manufacturerNameEn,''),MF.manufacturerName) as manufacturerName, 
		SUM(CONVERT(int, 
                         CS1.answer)) AS Answer,
                             (SELECT        coolersSurveys.answer
                                FROM            coolersSurveys INNER JOIN
                                                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId
                                WHERE        (coolersSurveys.visitId = V1.visitId) AND (coolersSurveys.coolerId = CS1.coolerId) AND (coolersQuestions.manufacturerId = CQ1.manufacturerId) AND 
                                                         (coolersQuestions.questionId = 55)) AS BadShelves,
                             (SELECT        coolersSurveys_1.answer
                                FROM            coolersSurveys AS coolersSurveys_1 INNER JOIN
                                                         coolersQuestions AS coolersQuestions_1 ON coolersSurveys_1.surveyQuestionId = coolersQuestions_1.surveyQuestionId
                                WHERE        (coolersSurveys_1.visitId = V1.visitId) AND (coolersSurveys_1.coolerId = CS1.coolerId) AND 
                                                         (coolersQuestions_1.manufacturerId = CQ1.manufacturerId) AND (coolersQuestions_1.questionId = 57)) AS EmptyShelves
FROM            visitDetails INNER JOIN
                         visits AS V1 ON visitDetails.visitId = V1.visitId INNER JOIN
                         outlets ON V1.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON V1.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         coolersSurveys AS CS1 ON V1.visitId = CS1.visitId INNER JOIN
                         coolersQuestions AS CQ1 ON CS1.surveyQuestionId = CQ1.surveyQuestionId INNER JOIN
                         manufacturers AS MF ON CQ1.manufacturerId = MF.manufacturerId
WHERE        (CQ1.questionId = 52) AND (visitDetails.statusId = 3) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (schedules.scheduleId >= @StartscheduleId) AND (schedules.scheduleId <= @EndscheduleId)
GROUP BY V1.visitId, V1.scheduleId, schedules.monthNo, monthes.monthName,monthes.monthNameEN, schedules.year, CS1.coolerId, CQ1.manufacturerId, MF.manufacturerName,MF.manufacturerNameEN
HAVING        (@manufacturerId = '-99' OR
                         CQ1.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID)))



END

GO

