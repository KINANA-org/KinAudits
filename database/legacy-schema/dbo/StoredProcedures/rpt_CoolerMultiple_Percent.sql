


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_CoolerMultiple_Percent]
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
		CQ1.manufacturerId, 
		ISNULL(NULLIF(MC1.manufacturerNameEN,''),MC1.manufacturerName) as manufacturerName,
		coolersSurveys.answer, 
		COUNT(coolersSurveys.answer) AS Answercnt, 
		SC1.scheduleId, 
        ISNULL(NULLIF(monthes.monthNameEn,''),monthes.monthName) as monthName, 
		SC1.year,
		(
						 SELECT        COUNT(coolersSurveys.coolerId) AS Expr1
FROM            coolersSurveys INNER JOIN
                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId INNER JOIN
                         visits ON coolersSurveys.visitId = visits.visitId INNER JOIN
						 outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId
						 Where (@outletId=-99 or outlets.outletId=@outletId)
						 AND (@chainId=-99 or outlets.chainId=@chainId)
						 AND (@outletTypeId=-99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId=-99 or outlets.districtId=@districtId)
						 AND (@regionId=-99 or regions.regionId=@regionId)
						 and (@cityId=-99 or regions.cityId=@cityId)
						 And (visits.scheduleId=SC1.scheduleId)
						 And (coolersQuestions.questionId=@QuestionId)
						 AND (coolersQuestions.manufacturerId=CQ1.manufacturerId)
						 ) as OutletCount
FROM            coolersSurveys INNER JOIN
                         coolersQuestions CQ1 ON coolersSurveys.surveyQuestionId = CQ1.surveyQuestionId INNER JOIN
                         manufacturers MC1 ON CQ1.manufacturerId = MC1.manufacturerId INNER JOIN
                         questions ON CQ1.questionId = questions.questionId INNER JOIN
                         visits ON coolersSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules as SC1 ON visits.scheduleId = SC1.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON SC1.monthNo = monthes.monthNo
						 inner Join visitDetails On visitDetails.visitId=visits.visitId 
WHERE        (questions.questionTypeId = 1) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (SC1.scheduleId >= @StartscheduleId) AND (SC1.scheduleId <= @EndscheduleId) AND 
                         (@Answer='-99' OR coolersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
						 and (visitDetails.statusId=3)
GROUP BY CQ1.manufacturerId, MC1.manufacturerName,MC1.manufacturerNameEN, SC1.scheduleId, monthes.monthName,monthes.monthNameEN, SC1.year,coolersSurveys.answer 
HAVING        (@manufacturerID = '-99' OR CQ1.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID)))




END

GO

