


CREATE PROCEDURE [dbo].[rpt_CoolerYesNoPercent]
@manufacturerId			    varchar(MAX)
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

SELECT        
		coolQ.manufacturerId, 
		ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) AS manufacturerName,
		COUNT(coolersSurveys.answer) AS Answer, SC1.scheduleId, 
        ISNULL(NULLIF(monthes.monthNameEN,''),monthes.monthName) AS monthName,
		SC1.year,(
						 SELECT        COUNT(visits.visitId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         coolersSurveys ON visits.visitId = coolersSurveys.visitId INNER JOIN
                         coolersQuestions ON coolersSurveys.surveyQuestionId = coolersQuestions.surveyQuestionId  
						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND (@chainId= -99 or outlets.chainId=@chainId)
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId)
						 AND (visits.scheduleId=SC1.scheduleId) And coolersQuestions.manufacturerId=coolQ.manufacturerId
                          and coolersQuestions.questionId=@QuestionId
						 ) as OutletCount
FROM            coolersSurveys INNER JOIN
                         coolersQuestions coolQ ON coolersSurveys.surveyQuestionId = coolQ.surveyQuestionId INNER JOIN
                         manufacturers ON coolQ.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON coolQ.questionId = questions.questionId INNER JOIN
                         visits ON coolersSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules as SC1 ON visits.scheduleId = SC1.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON SC1.monthNo = monthes.monthNo
WHERE        (questions.questionTypeId = 2) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (SC1.scheduleId >= @StartscheduleId) AND (SC1.scheduleId <= @EndscheduleId) AND 
                         (coolersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY coolQ.manufacturerId, manufacturers.manufacturerName,manufacturers.manufacturerNameEN, SC1.scheduleId, monthes.monthName,monthes.monthNameEN, SC1.year
HAVING        (@manufacturerID = '-99') OR
                         (coolQ.manufacturerId IN (Select Value from rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

