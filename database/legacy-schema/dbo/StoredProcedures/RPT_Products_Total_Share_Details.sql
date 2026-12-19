




CREATE PROCEDURE [dbo].[RPT_Products_Total_Share_Details]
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
@questionId			varchar(255),
@answer				nvarchar(500),
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN     
------------------------------------ Code to seprate Question 1 and Question2----------------------     
DECLARE 
@questionId1 nvarchar(50),
@questionId2 nvarchar(50),
@CommaIndex int
SELECT @CommaIndex=CHARINDEX ( ',',@questionId);  
SELECT @questionId1 = SUBSTRING(@questionId, 0, @CommaIndex);  
SELECT @questionId2 = SUBSTRING(@questionId, @CommaIndex+1,len(@questionId)); 
------------------------------------ End Code to seprate Question 1 and Question2---------------------- 
SELECT  DISTINCT      
segments_1.segmentId,
ISNULL(NULLIF(segments_1.segmentNameEn,''), segments_1.segmentName) as segmentName,
ISNULL(NULLIF(man.manufacturerNameEN,''), man.manufacturerName) as manufacturerName,
ISNULL(NULLIF(OU1.outletNameEn,''), OU1.outletName) as outletName,OU1.outletId,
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
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId 
WHERE        (productsQuestions.questionId = @questionId1) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId And products.productId=pr0.productId
		
),0) as TotalProductsWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId 
WHERE        (productsQuestions.questionId = @questionId1) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId
		------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017
),0) as TotalBrandsWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId 
WHERE        (productsQuestions.questionId = @questionId1) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId 
			------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017
),0) as  TotalManufacturersWarmViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						  products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = @questionId1)   and productsSurveys.visitId=Currentvisit.visitId
------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
--AND (brands.segmentId = segments_1.segmentId)
------------Change 02_06_2017
),0) as  TotalSegmentsWarmViews
-------------------------- Total Cold Views -------------------------------------------

,isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId 
WHERE        (productsQuestions.questionId = @questionId2) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId And products.productId=pr0.productId
),0) as TotalProductsColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = @questionId2) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId AND
			brands.brandId =Br1.brandId
		------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017
),0) as TotalBrandsColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						 products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId 
WHERE        (productsQuestions.questionId = @questionId2) AND (brands.segmentId = segments_1.segmentId)  and 
			brands.manufacturerId=Br1.manufacturerId and productsSurveys.visitId=Currentvisit.visitId
			------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
------------Change 02_06_2017 
),0) as  TotalManufacturersColdViews,
isNull((SELECT Sum(CONVERT(float, productsSurveys.answer))
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
						  products  on products.productId=productsQuestions.productId INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         segments ON brands.segmentId = segments.segmentId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = @questionId2)   and productsSurveys.visitId=Currentvisit.visitId
------------Change 02_06_2017
AND ( products.productId IN(Select Value FROM rpt_FnSplit(@productId)))
--AND (brands.segmentId = segments_1.segmentId)
------------Change 02_06_2017
),0) as  TotalSegmentsColdViews,periods.periodId,periods.periodNameEN


----------------------------------------------------------------------------------------
FROM            productsSurveys AS productsSurveys_1 INNER JOIN
                         productsQuestions AS productsQuestions_1 ON productsSurveys_1.surveyQuestionId = productsQuestions_1.surveyQuestionId INNER JOIN
						 products as pr0 on pr0.productId=productsQuestions_1.productId INNER JOIN
                         brands AS Br1 ON br1.brandId = pr0.brandId INNER JOIN
                         questions ON productsQuestions_1.questionId = questions.questionId INNER JOIN
						 categories cat ON pr0.categoryId = cat.categoryId INNER JOIN
                         packs ON pr0.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         segments AS segments_1 ON Br1.segmentId = segments_1.segmentId 
						 Inner Join classifications ON cat.classificationId = classifications.classificationId INNER JOIN
						 industries ON segments_1.industryId = industries.industryId Inner join
                         visits as Currentvisit ON productsSurveys_1.visitId = Currentvisit.visitId INNER JOIN
                         outlets OU1 ON Currentvisit.outletId = OU1.outletId INNER JOIN
                         schedules ON Currentvisit.scheduleId = schedules.scheduleId INNER JOIN
						 monthes On monthes.monthNo=schedules.monthNo Inner join
                         districts ON OU1.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         visitDetails ON Currentvisit.visitId = visitDetails.visitId INNER JOIN
                         manufacturers man On man.manufacturerId=Br1.manufacturerId Inner join
						 campaignsProducts ON pr0.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
Where
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU1.districtId = @districtId) AND 
((@chainId = -99 OR OU1.chainId = @chainId) OR (@chainId = -88 AND OU1.chainId IS NOT NULL) OR (@chainId = -77 AND OU1.chainId IS NULL)) AND
(@outletTypeId = -99 OR OU1.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR OU1.outletId=@outletId ) AND
(Currentvisit.outletId=ou1.outletId) and
(@categoryId = -99 OR pr0.categoryId = @categoryId) AND 
(@packUseId = -99 OR packs.packUseId = @packUseId) AND 
(@industryId=-99 or industries.industryId=@industryId) and
(@segmentId = -99 OR segments_1.segmentId = @segmentId) AND 
(@manufacturerId='-99' or Br1.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR Br1.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
questions.questionId in(@questionId1,@questionId2) and
(@productId='-99' Or pr0.productId IN (Select Value from rpt_FnSplit(@productId))) AND
(@fromScheduleId=-99 OR Currentvisit.scheduleId >= @fromscheduleId) AND 
(@toscheduleId=-99 OR Currentvisit.scheduleId <= @toscheduleId) AND 
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)

ORDER BY Currentvisit.visitId , segments_1.segmentId, segmentName
END

GO

