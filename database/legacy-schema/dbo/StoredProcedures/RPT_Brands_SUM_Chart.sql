



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Brands_SUM_Chart]
@campaignId				int,
@cityId					int,
@regionId				int,
@districtId				int,
@outletTypeId			int,
@chainId				int,
@outletId				int,
@manufacturerId         varchar(255),
@brandId				varchar(255),
@questionId				varchar(MAX),
@fromScheduleId         int,
@toScheduleId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				Datetime,
@endDate				Datetime
AS
BEGIN


SELECT        
brandsQuestions.questionId, 
ISNULL(NULLIF(CAST(questions.questionTextEn as nvarchar),''),questions.questionShortText) as questionName, questions.questionTypeId, 
visitDetails.endTime, 
SUM(CAST(brandsSurveys.answer as int)) as answer, brandsQuestions.brandId, 
ISNULL(NULLIF(CAST(outlets.outletNameEn as nvarchar),''),outlets.outletName) as outletName, 
ISNULL(NULLIF(CAST(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName, 
ISNULL(NULLIF(CAST(regions.regionNameEn as nvarchar),''),regions.regionName) as regionName, 
ISNULL(NULLIF(CAST(cities.cityNameEn as nvarchar),''),cities.cityName) as cityName,
ISNULL(NULLIF(CAST(brands.brandNameEn as nvarchar),''),brands.brandName) as brandName, visits.outletId, regions.regionId, regions.cityId, schedules.year,monthes.monthNameEN,
districts.districtId, schedules.scheduleId,Perio.periodId, Perio.periodNameEN,manufacturers.manufacturerId,manufacturers.manufacturerNameEN  as manufacturerName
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
						 manufacturers ON brands.manufacturerId=manufacturers.manufacturerId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId Inner Join
						 monthes ON schedules.monthNo=monthes.monthNo INNER Join
						 campaignsBrands On brands.brandId=campaignsBrands.brandId Inner Join
						 campaigns On campaignsBrands.campaignId=campaigns.campaignId 
						 LEFT OUTER JOIN periods as Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails.endTime AND Perio.toDate >= visitDetails.endTime
Where
(campaigns.campaignId=@campaignId) AND
(questions.questionTypeId = 4 OR questions.questionTypeId = 3) AND
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND 
(@outletTypeId = -99 OR outlets.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR outlets.outletId=@outletId ) AND
(visits.outletId=outlets.outletId) and
((@fromScheduleId=-99 Or visits.scheduleId >= @fromscheduleId) AND (@toScheduleId=-99 OR  visits.scheduleId <= @toScheduleId)) AND
((@fromPeriodId=-99 OR Perio.periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR Perio.periodId<=@toPeriodId)) AND
((@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate)) AND
(@manufacturerId='-99' or brands.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR brands.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(brandsQuestions.questionId in(SELECT Value FROM rpt_FnSplit(@questionId)))
GROUP BY brandsQuestions.questionId, questions.questionTextEN,questions.questionShortText, questions.questionTypeId, visitDetails.endTime, brandsQuestions.brandId, 
                         outlets.outletName,outlets.outletNameEN, districts.districtName, districts.districtNameEN , regions.regionName, regions.regionNameEN , cities.cityName , cities.cityNameEN , brands.brandName , brands.brandNameEN , visits.outletId, regions.regionId, regions.cityId, 
                         districts.districtId, schedules.scheduleId,campaigns.campaignId,Perio.periodId,Perio.periodNameEN,districts.regionId,outlets.districtId,outlets.chainId,outlets.outletId,
						 outlets.outletTypeId,visits.scheduleId,brands.manufacturerId,brands.brandId,brandsQuestions.questionId,schedules.year,monthes.monthNameEN,manufacturers.manufacturerNameEN,manufacturers.manufacturerId
        




END

GO

