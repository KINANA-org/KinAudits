




CREATE PROCEDURE [dbo].[RPT_Product_MultipleChoice_Chart]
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
@packUseId		int,
@segmentId			int,
@industryId			int,
@productId			varchar(MAX),
@questionId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime,
@Answer					nvarchar(255)
AS
BEGIN

SELECT        
			ProductsQuestions.ProductId, manufacturers.manufacturerId,brands.brandId,
			ISNULL(NULLIF(Cast(Products.ProductNameEN as nvarchar(MAX)),''),Products.ProductName) as ProductName, 
			ISNULL(NULLIF (manufacturers.manufacturerNameEN, ''), manufacturers.manufacturerName) AS manufacturerName, ISNULL(NULLIF (brands.brandNameEN, 
                         ''), brands.brandName) AS brandName,
			COUNT(ProductsSurveys.answer) AS Expr1, 
			sc1.scheduleId, 
            ISNULL(NULLIF(Cast(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName, 
			sc1.year,ProductsSurveys.answerEN as answer,
									 (
						 SELECT        COUNT(outlets.outletId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 campaignsVisits On campaignsVisits.visitId=visits.visitId Inner Join
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
						 LEFT OUTER JOIN periods ON periods.campaignId = campaignsVisits.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
						 Where (@outletId= -99 or outlets.outletId=@outletId)
						 AND ((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL))
						 AND (@outletTypeId= -99 or outlets.outletTypeId=@outletTypeId)
						 AND (@districtId= -99 or outlets.districtId=@districtId)
						 AND (@regionId= -99 or regions.regionId=@regionId)
						 and (@cityId= -99 or cities.cityId=@cityId) AND
						 (@fromScheduleId=-99 OR (visits.scheduleId = sc1.scheduleId)) AND
														 (@fromPeriodId=-99 OR (periods.periodId=Perio.periodId)) AND
														 (@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
														 (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
						 (visitDetails.statusId=3) AND  (@campaignId=-99 OR campaignsVisits.campaignId=@campaignId) 
						 ) as OutletCount,Perio.periodId,perio.periodNameEn
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         products ON productsQuestions.productId = products.productId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         questions ON productsQuestions.questionId = questions.questionId INNER JOIN
                         schedules sc1 ON visits.scheduleId = sc1.scheduleId INNER JOIN
                         monthes ON sc1.monthNo = monthes.monthNo INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         categories ON products.categoryId = categories.categoryId INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         classifications ON categories.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId Inner join
						 manufacturers On manufacturers.manufacturerId=brands.manufacturerId Inner join
						 campaignsProducts ON products.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
						LEFT OUTER JOIN periods Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails.endTime AND Perio.toDate >= visitDetails.endTime
WHERE
(visitDetails.statusId = 3) AND 
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND
(@outletTypeId = -99 OR outlets.outletTypeId = @outletTypeId) AND 
(@outletId= -99 OR outlets.outletId=@outletId ) AND
(@manufacturerId='-99' or brands.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR products.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(@productId = '-99' OR products.productId IN (SELECT Value FROM rpt_FnSplit(@productId))) AND 
(@categoryId = -99 OR products.categoryId = @categoryId) AND 
(@packUseId = -99 OR packs.packUseId = @packUseId) AND 
(@industryId= -99 or industries.industryId=@industryId) and
(@segmentId = - 99 OR classifications.segmentId = @segmentId) and
(@campaignId=-99 OR campaignsProducts.campaignId = @campaignId) and
(questions.questionId =@questionId) And
(ProductsSurveys.answer=@Answer) AND
--------------------------------------------------------------------------------
(@fromScheduleId=-99 OR visits.scheduleId >= @fromscheduleId) AND 
(@toScheduleId=-99 OR visits.scheduleId <= @toscheduleId) AND
(@fromPeriodId=-99 OR Perio.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR Perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' Or visitDetails.endTime>=@startDate) AND
(@endDate='09/09/1900' Or visitDetails.endTime<=@endDate)

GROUP BY ProductsQuestions.ProductId, Products.ProductName,Products.ProductNameEN, sc1.scheduleId, monthes.monthName,monthes.monthNameEN, sc1.year,ProductsSurveys.answerEN ,Perio.periodId,perio.periodNameEn,manufacturers.manufacturerId,brands.brandId,
manufacturers.manufacturerNameEN, manufacturers.manufacturerName,brands.brandNameEN, brands.brandName
HAVING        (@ProductID = '-99') OR
                         (ProductsQuestions.ProductId IN (SELECT Value FROM rpt_FnSplit(@ProductID)))
						 
						 
						 
						 END

GO

