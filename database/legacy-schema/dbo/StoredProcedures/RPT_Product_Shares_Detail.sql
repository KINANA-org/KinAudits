





CREATE PROCEDURE [dbo].[RPT_Product_Shares_Detail]
@campaignId			int,
@cityId				int,
@regionId			int,
@districtId			int,
@chainId			int,
@outletTypeId		int,
@outletId			int,
@fromScheduleId		int,
@toScheduleId		int,
@brandId			varchar(MAX),
@manufacturerId		varchar(MAX),
@classificationId	int,
@categoryId			int,
@packUseId			int,
@segmentId			int,
@industryId			int,
@productId			varchar(MAX),
@questionId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN     
SELECT  DISTINCT      
segments_1.segmentId, 
ISNULL(NULLIF(Cast(segments_1.segmentNameEn as nvarchar),''),segments_1.segmentName) as segmentName,
ISNULL(NULLIF(CAST(man.manufacturerNameEn as nvarchar),''),man.manufacturerName) as manufacturerName,
ISNULL(NULLIF(CAST(OU1.outletNameEn as nvarchar),''),OU1.outletName) as outletName,
Currentvisit.visitId, 
visitDetails.endTime ,
districts.districtId,
ISNULL(NULLIF(Cast(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName,
regions.regionId,
ISNULL(NULLIF(Cast(regions.regionNameEn as nvarchar),''),regions.regionName) as regionName,
cities.cityId,
ISNULL(NULLIF(Cast(cities.cityNameEn as nvarchar),''),cities.cityName) as cityName,
schedules.scheduleId,schedules.monthNo,
ISNULL(NULLIF(Cast(monthes.monthNameEn as nvarchar),''),monthes.monthName) as monthName,
schedules.year,
Br1.brandId,
ISNULL(NULLIF(Cast(Br1.brandNameEn as nvarchar),''),Br1.brandName) as brandName,
ISNULL(NULLIF(Cast(pr0.productNameEn as nvarchar),''),pr0.productName) as productName,
man.manufacturerId,pr0.productId ,pr0.productNameEN
,(SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = @questionId) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId And products.productId=pr0.productId
		
) as TotalProductsViews,
(SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = @questionId) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId
------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017		
) as TotalBrandsViews,
(SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = @questionId) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId 
			------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017
) as TotalManufacturersViews,
(SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						  products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = @questionId)   and productsSurveys.visitId=Currentvisit.visitId
------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
--AND (brands.segmentId = segments_1.segmentId)
------------Change 02_06_2017
) as TotalSegments
,periods.periodId,periods.periodNameEN


FROM            productsSurveys AS productsSurveys_1 INNER JOIN
                         productsQuestions AS productsQuestions_1 ON productsSurveys_1.surveyQuestionId = productsQuestions_1.surveyQuestionId INNER JOIN
						 products as pr0 on pr0.productId=productsQuestions_1.productId INNER JOIN
                         brands AS Br1 ON br1.brandId = pr0.brandId INNER JOIN
                         questions ON productsQuestions_1.questionId = questions.questionId INNER JOIN
						 categories cat ON pr0.categoryId = cat.categoryId INNER JOIN
                         packs ON pr0.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
						 classifications ON cat.classificationId = classifications.classificationId INNER JOIN
                         segments AS segments_1 ON Br1.segmentId = segments_1.segmentId INNER JOIN
						 industries ON segments_1.industryId = industries.industryId Inner join
                         visits as Currentvisit ON productsSurveys_1.visitId = Currentvisit.visitId INNER JOIN
                         outlets OU1 ON Currentvisit.outletId = OU1.outletId INNER JOIN
                         schedules ON Currentvisit.scheduleId = schedules.scheduleId INNER JOIN
						 monthes On monthes.monthNo=schedules.monthNo Inner join
                         districts ON OU1.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         visitDetails ON Currentvisit.visitId = visitDetails.visitId INNER JOIN
                         manufacturers man On man.manufacturerId=Br1.manufacturerId Inner Join
						campaignsProducts ON pr0.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
						LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
 
Where
(campaigns.campaignId=@campaignId) AND
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU1.districtId = @districtId) AND 
((@chainId = -99 OR OU1.chainId = @chainId) OR (@chainId = -88 AND OU1.chainId IS NOT NULL) OR (@chainId = -77 AND OU1.chainId IS NULL)) AND
(@outletTypeId = -99 OR OU1.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR OU1.outletId=@outletId ) AND
(Currentvisit.outletId=ou1.outletId) and
(@classificationId=-99 Or classifications.classificationId=@classificationId) AND
(@categoryId = -99 OR pr0.categoryId = @categoryId) AND 
(@packUseId = -99 OR packs.packUseId = @packUseId) AND 
(@industryId=-99 or industries.industryId=@industryId) and
(@segmentId = -99 OR segments_1.segmentId = @segmentId) AND 
(@manufacturerId='-99' or Br1.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR Br1.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(@productId='-99' OR pr0.productId IN(Select Value FROM rpt_FnSplit(@productId))) AND
questions.questionId = @questionId AND
(@fromScheduleId=-99 OR Currentvisit.scheduleId >= @fromscheduleId) AND 
(@toscheduleId=-99 OR Currentvisit.scheduleId <= @toscheduleId) AND 
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)
ORDER BY Currentvisit.visitId , segments_1.segmentId, segmentName
END

GO

