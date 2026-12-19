



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Brands_Shares_Chart]
@campaignId				int,
@cityId					int,
@regionId				int,
@districtId				int,
@outletTypeId			int,
@chainId				int,
@outletId				int,
@manufacturerId         varchar(255),
@brandId				varchar(255),
@questionId				int,
@fromScheduleId         int,
@toScheduleId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				Datetime,
@endDate				Datetime
AS
BEGIN
SELECT  DISTINCT      
segments_1.segmentId, 
ISNULL(NULLIF(Cast(segments_1.segmentNameEn as nvarchar),''),segments_1.segmentName) as segmentName,
man.manufacturerId, 
ISNULL(NULLIF(CAST(man.manufacturerNameEn as nvarchar),''),man.manufacturerName) as manufacturerName,
ISNULL(NULLIF(CAST(OU1.outletNameEn as nvarchar),''),OU1.outletName) as outletName,
Currentvisit.visitId, visitDetails.endTime ,districts.districtId,
ISNULL(NULLIF(CAST(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName,
regions.regionId,
ISNULL(NULLIF(CAST(regions.regionNameEn as nvarchar),''),regions.regionName) AS regionName,
cities.cityId,
ISNULL(NULLIF(Cast(cities.cityNameEn as nvarchar),''),cities.cityName) AS cityName,
schedules.scheduleId,schedules.monthNo,
ISNULL(NULLIF(Cast(monthes.monthName as nvarchar),''),monthes.monthName) AS monthName,
schedules.year,
Br1.brandId,
ISNULL(NULLIF(CAST(Br1.brandNameEn as nvarchar),''),Br1.brandName) AS brandName,Perio.periodId,Perio.periodNameEN
,(SELECT Sum(CONVERT(float, brandsSurveys.answer))
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
						 segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON brandsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (brandsQuestions.questionId = @questionId)   AND (brands.segmentId = segments_1.segmentId)  
			AND brands.manufacturerId=Br1.manufacturerId and brandsSurveys.visitId=Currentvisit.visitId AND
			Brands.brandId= Br1.brandId 
) as TotalBrandsViews,
(SELECT Sum(CONVERT(float, brandsSurveys.answer))
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
						 segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON brandsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (brandsQuestions.questionId = @questionId) and 
			brands.manufacturerId=Br1.manufacturerId and brandsSurveys.visitId=Currentvisit.visitId AND (brands.segmentId = segments_1.segmentId) 
		AND (brands.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId)))	 
) as TotalManufacturersViews,

(SELECT Sum(CONVERT(float, brandsSurveys.answer))
FROM            brandsSurveys INNER JOIN
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
						  brands  on brands.brandId=brandsQuestions.brandId INNER JOIN
                        segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON brandsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (brandsQuestions.questionId = @questionId) AND 

  brandsSurveys.visitId=Currentvisit.visitId
  ------------Change 02_06_2017
AND (brands.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId)))
--and (brands.segmentId = segments_1.segmentId) 
------------Change 02_06_2017
) as TotalSegments
FROM            brandsSurveys AS brandsSurveys_1 INNER JOIN
                         brandsQuestions AS brandsQuestions_1 ON brandsSurveys_1.surveyQuestionId = brandsQuestions_1.surveyQuestionId INNER JOIN
                         brands AS Br1 ON brandsQuestions_1.brandId = Br1.brandId INNER JOIN
						 segments AS segments_1 ON Br1.segmentId = segments_1.segmentId INNER JOIN
                         questions ON brandsQuestions_1.questionId = questions.questionId INNER JOIN
                         visits as Currentvisit ON brandsSurveys_1.visitId = Currentvisit.visitId INNER JOIN
                         outlets OU1 ON Currentvisit.outletId = OU1.outletId INNER JOIN
                         schedules ON Currentvisit.scheduleId = schedules.scheduleId INNER JOIN
						 monthes On monthes.monthNo=schedules.monthNo Inner join
                         districts ON OU1.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         visitDetails ON Currentvisit.visitId = visitDetails.visitId INNER JOIN
                         manufacturers man On man.manufacturerId=Br1.manufacturerId Inner Join
						 campaignsBrands On Br1.brandId=campaignsBrands.brandId Inner join
						 campaigns ON campaignsBrands.campaignId=campaigns.campaignId
                         LEFT OUTER JOIN periods as Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails.endTime AND Perio.toDate >= visitDetails.endTime

Where
(campaigns.campaignId=@campaignId) AND
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU1.districtId = @districtId) AND 
((@chainId = -99 OR OU1.chainId = @chainId) OR (@chainId = -88 AND OU1.chainId IS NOT NULL) OR (@chainId = -77 AND OU1.chainId IS NULL)) AND 
(@outletTypeId = -99 OR OU1.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR OU1.outletId=@outletId ) AND
(Currentvisit.outletId=ou1.outletId) and
(@fromScheduleId=-99 Or Currentvisit.scheduleId >= @fromscheduleId) AND 
(@toScheduleId=-99 OR  Currentvisit.scheduleId <= @toScheduleId) AND 
(@fromPeriodId=-99 OR Perio.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR Perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
(@manufacturerId='-99' or Br1.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR Br1.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
questions.questionId = @questionId

ORDER BY Currentvisit.visitId, segments_1.segmentId, segmentName



END

GO

