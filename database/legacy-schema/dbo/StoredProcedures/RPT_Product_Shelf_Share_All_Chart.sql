





Create PROCEDURE [dbo].[RPT_Product_Shelf_Share_All_Chart]
@cityId				int,
@regionId			int,
@districtId			int,
@chainId			int,
@outletTypeId		int,
@outletId			int,
@fromscheduleId		int,
@toscheduleId		int,
@brandId			varchar(MAX),
@manufactureId		varchar(MAX),
@classificationId	int,
@categoryId			int,
@packtypeId			int,
@packusageId		int,
@packId				int,
@industryId         int,
@segmentId			int
AS
BEGIN     
SELECT  DISTINCT      
segments_1.segmentId,
ISNULL(NULLIF(segments_1.segmentNameEn,''), segments_1.segmentName) as segmentName,
ISNULL(NULLIF(man.manufacturerNameEN,''), man.manufacturerName) as manufacturerName,
ISNULL(NULLIF(OU1.outletNameEn,''), OU1.outletName) as outletName,
Currentvisit.visitId, 
visitDetails.endTime ,
districts.districtId,
ISNULL(NULLIF(districts.districtNameEN,''), districts.districtName) as districtName,
regions.regionId,
ISNULL(NULLIF(regions.regionNameEn,''),regions.regionName) as regionName,
cities.cityId,
ISNULL(NULLIF(cities.cityNameEn,''),cities.cityName) as cityName,
schedules.scheduleId,
schedules.
monthNo,
ISNULL(NULLIF(monthes.monthNameEn,''),monthes.monthName) as monthName,
schedules.year,
Br1.brandId,
ISNULL(NULLIF(Br1.brandNameEN,''), Br1.brandName) as brandName,
ISNULL(NULLIF(pr0.productNameEn,''),pr0.productName) as productName,
	man.manufacturerId,pr0.productId

-------------------------- Total Warm Views -------------------------------------------
,isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 42) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId And products.productId=pr0.productId
		
),0) as TotalProductsWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 42) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId
		
),0) as TotalBrandsWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 42) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId 
),0) as  TotalManufacturersWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						  products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 42) AND (brands.segmentId = segments_1.segmentId)  and productsSurveys.visitId=Currentvisit.visitId

),0) as  TotalSegmentsWarmViews
-------------------------- Total Cold Views -------------------------------------------

,isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 46) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId And products.productId=pr0.productId
		
),0) as TotalProductsColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 46) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId
		
),0) as TotalBrandsColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 46) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId 
),0) as  TotalManufacturersColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						  products  on products.productId=productsQuestions.productId INNER JOIN
						 categories on categories.categoryId=products.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId
WHERE        (productsQuestions.questionId = 46) AND (brands.segmentId = segments_1.segmentId)  and productsSurveys.visitId=Currentvisit.visitId

),0) as  TotalSegmentsColdViews


----------------------------------------------------------------------------------------
FROM            productsSurveys AS productsSurveys_1 INNER JOIN
                         productsQuestions AS productsQuestions_1 ON productsSurveys_1.surveyQuestionId = productsQuestions_1.surveyQuestionId INNER JOIN
						 products as pr0 on pr0.productId=productsQuestions_1.productId INNER JOIN
						 categories on categories.categoryId=pr0.categoryId INNER JOIN
						 classifications on classifications.classificationId=categories.classificationId INNER JOIN
                         brands AS Br1 ON br1.brandId = pr0.brandId INNER JOIN
                         questions ON productsQuestions_1.questionId = questions.questionId INNER JOIN

						 --categories cat ON pr0.categoryId = cat.categoryId INNER JOIN
                         packs ON pr0.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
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
                         manufacturers man On man.manufacturerId=Br1.manufacturerId 
Where
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU1.districtId = @districtId) AND 
(@chainId = -99 OR OU1.chainId = @chainId) AND 
(@outletTypeId = -99 OR OU1.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR OU1.outletId=@outletId ) AND
(Currentvisit.outletId=ou1.outletId) and
(Currentvisit.scheduleId >= @fromscheduleId) AND 
(Currentvisit.scheduleId <= @toscheduleId) AND 

(@classificationId=-99 Or classifications.classificationId=@classificationId) AND
(@categoryId = -99 OR pr0.categoryId = @categoryId) AND 
(@packtypeId = -99 OR packTypes.packTypeId = @packtypeId) AND 
(@packusageId = -99 OR packs.packUseId = @packusageId) AND 
(@packId = -99 OR packs.packId = @packId) AND 
--(@segmentId = -99 OR cat.segmentId = @segmentId) AND 
(@industryId=-99 or industries.industryId=@industryId) and


(@segmentId = -99 OR segments_1.segmentId = @segmentId) AND 
(@manufactureId='-99' or Br1.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufactureId))) AND
(@brandId = '-99' OR Br1.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
questions.questionId in(42,46)

ORDER BY Currentvisit.visitId , segments_1.segmentId, segmentName
END

GO

