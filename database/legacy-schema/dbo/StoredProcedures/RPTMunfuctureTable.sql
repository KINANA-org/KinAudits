


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPTMunfuctureTable]
@OutletID			int ,
@manufacturerID		nvarchar(MAX),
@QuestionID			int,
@districtId			int,
@regionId			int,
@cityId				int,
@StartScheduleID	bigint,
@EndScheduleID		bigint

AS
BEGIN
SELECT        ISNULL(NULLIF(questions.questionTextEN,''),questions.questionShortText) as questionShortText, 
			  manufacturersSurveys.answer, 
			  visitDetails.endTime, 
			  ISNULL(NULLIF(outlets.outletNameEN,''),outlets.outletName) as outletName, 
			  ISNULL(NULLIF(districts.districtNameEn,''),districts.districtName) as districtName, 
			  ISNULL(NULLIF(regions.regionNameEN,''),regions.regionName) as regionName, 
			  ISNULL(NULLIF(cities.cityNameEn,''),cities.cityName) as cityName,
              ISNULL(NULLIF(manufacturers.manufacturerNameEN,''),manufacturers.manufacturerName) as manufacturerName
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         questionTypes ON questions.questionTypeId = questionTypes.questionTypeId INNER JOIN
                         visits ON manufacturersSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         manufacturers ON manufacturersQuestions.manufacturerId = manufacturers.manufacturerId
WHERE        
		(@manufacturerID = '-99' OR manufacturersQuestions.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID))) 
		
		and (manufacturersQuestions.questionId = @QuestionID) 
		AND (@OutletID = -99 OR visits.outletId = @OutletID)
        AND (@districtId=-99 Or outlets.districtId=@districtId) 
		AND (@regionId=-99 OR districts.regionId=@regionId) 
		AND (@cityId=-99 OR regions.cityId=@cityId)
		AND (scheduleId>=@StartScheduleID AND scheduleId<=@EndScheduleID )

						 



						 
						 
END

GO

