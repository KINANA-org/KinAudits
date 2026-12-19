



CREATE PROCEDURE [dbo].[rpt_manufacturersYesNoPercent]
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

SELECT        manQ.manufacturerId, 
			  ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName, COUNT(manufacturersSurveys.answer) AS Answer, SC1.scheduleId, 
                         monthes.monthName, SC1.year,(
						
						  SELECT        COUNT(visits.visitId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         manufacturersSurveys ON visits.visitId = manufacturersSurveys.visitId INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND (@chainId= -99 or outlets.chainId=@chainId)
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId)
						 AND (visits.scheduleId=SC1.scheduleId)
						 and (visitDetails.statusId=3)
						  And manufacturersQuestions.manufacturerId=manQ.manufacturerId
						  and manufacturersQuestions.questionId=@QuestionId
						 ) as OutletCount
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions manQ ON manufacturersSurveys.surveyQuestionId = manQ.surveyQuestionId INNER JOIN
                         manufacturers ON manQ.manufacturerId = manufacturers.manufacturerId INNER JOIN
                         questions ON manQ.questionId = questions.questionId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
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
                         (manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY manQ.manufacturerId, manufacturers.manufacturerName,manufacturers.manufacturerNameEN , SC1.scheduleId, monthes.monthName, SC1.year
HAVING        (@manufacturerID = '-99') OR
                         (manQ.manufacturerId  IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

