




Create PROCEDURE [dbo].[RPT_Manufacture_MultipleChoice_Table]
@campaignId					int,
@manufacturerId			    varchar(MAX)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@fromScheduleId			bigint
,@toScheduleId				bigint
,@answer					nvarchar(255)
,@questionId				int
AS
BEGIN

SELECT        
			manufacturersQuestions.manufacturerId, 
			ISNULL(NULLIF(Cast(manufacturers.manufacturerNameEN as nvarchar),''),manufacturers.manufacturerName) as manufacturerName, 
			COUNT(manufacturersSurveys.answer) AS Expr1, 
			SC1.scheduleId, 
            ISNULL(NULLIF(Cast(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName, 
			SC1.year,manufacturersSurveys.answer,
									 (
						 SELECT        COUNT(outlets.outletId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND (@chainId= -99 or outlets.chainId=@chainId)
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId)
						 and (visits.scheduleId=SC1.scheduleId)
						 and (visitDetails.statusId=3)
						 ) as OutletCount
FROM            manufacturersSurveys INNER JOIN
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId INNER JOIN
						 campaignsManufacturers On manufacturers.manufacturerId=campaignsManufacturers.manufacturerId  Inner Join
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules SC1 ON visits.scheduleId = SC1.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON SC1.monthNo = monthes.monthNo
WHERE					(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId) AND
						(questions.questionTypeId = 1) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND (@chainId = -99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = -99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@districtId = -99 OR
                         outlets.districtId = @districtId) AND (@regionId = -99 OR
                         regions.regionId = @regionId) AND (@cityId = -99 OR
                         regions.cityId = @cityId) AND (SC1.scheduleId >= @fromScheduleId) AND (SC1.scheduleId <= @toScheduleId) AND 
                         (@Answer='-99' OR manufacturersSurveys.answer = @Answer) AND (questions.questionId = @QuestionId)
GROUP BY manufacturersQuestions.manufacturerId, manufacturers.manufacturerName,manufacturers.manufacturerNameEN, SC1.scheduleId, monthes.monthName,monthes.monthNameEN, SC1.year,manufacturersSurveys.answer 
HAVING        (@manufacturerID = '-99') OR
                         (manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
						 
						 
						 
						 END

GO

