



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_BrandSurveyTable]


@fromSchedule		int,
@toSchedule			int,
@OutletID			int = 0,
@BrandID		    int,
@QuestionID			int,
@cityID				int,
@regionId			int,
@districtId			int
AS
BEGIN

SELECT        brandsQuestions.questionId, ISNULL(NULLIF(questions.questionTextEn,''),questions.questionShortText) as questionShortText, questions.questionTypeId, visitDetails.endTime, brandsSurveys.answer, brandsQuestions.brandId, 
                         ISNULL(NULLIF(outlets.outletNameEn,''),outlets.outletName) as outletName, 
						 ISNULL(NULLIF(districts.districtNameEn,''),districts.districtName) as districtName, ISNULL(NULLIF(regions.regionNameEn,''),regions.regionName) as regionName, 
						 ISNULL(NULLIF(cities.cityNameEn,''),cities.cityName) as cityName,ISNULL(NULLIF(brands.brandNameEn,''),brands.brandName) as brandName, visits.outletId, regions.regionId, regions.cityId, 
                         districts.districtId, schedules.scheduleId
FROM            questions INNER JOIN
                         brandsQuestions ON questions.questionId = brandsQuestions.questionId INNER JOIN
                         brandsSurveys ON brandsQuestions.surveyQuestionId = brandsSurveys.surveyQuestionId INNER JOIN
                         visits ON brandsSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
GROUP BY brandsQuestions.questionId, questions.questionTextEN,questions.questionShortText, questions.questionTypeId, visitDetails.endTime, brandsSurveys.answer, brandsQuestions.brandId, 
                         outlets.outletName,outlets.outletNameEN, districts.districtName, districts.districtNameEN , regions.regionName, regions.regionNameEN , cities.cityName , cities.cityNameEN , brands.brandName , brands.brandNameEN , visits.outletId, regions.regionId, regions.cityId, 
                         districts.districtId, schedules.scheduleId
HAVING        
(schedules.scheduleId>=@fromSchedule and schedules.scheduleId<=@toSchedule) AND
(brandsQuestions.brandId = @BrandID) AND 
(@OutletID = 0 OR visits.outletId = @OutletID) AND 
(@cityID = 0 OR regions.cityId = @cityId) AND 
(@regionId = 0 OR regions.regionId = @regionId) AND 
(@districtId = 0 OR districts.districtId = @districtId)




						 END

GO

