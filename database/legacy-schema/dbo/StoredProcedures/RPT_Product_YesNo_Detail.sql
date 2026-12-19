





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Product_YesNo_Detail] 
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
@answer				nvarchar(500),
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN
SELECT      
ISNULL(NULLIF(CAST(cities_1.cityNameEn as nvarchar),''),cities_1.cityName) as cityName,
ISNULL(NULLIF(CAST(regions_1.regionNameEn as nvarchar),''),regions_1.regionName) as regionName,
ISNULL(NULLIF(CAST(districts_1.districtNameEn as nvarchar),''),districts_1.districtName) as districtName,
ISNULL(NULLIF(CAST(outlets_1.outletNameEn as nvarchar),''),outlets_1.outletName) as outletName,
visits_1.visitId, sc1.scheduleId, sc1.monthNo, ISNULL(NULLIF (monthes_1.monthNameEN, ''), monthes_1.monthName) AS monthName, sc1.year, ISNULL(NULLIF (CAST(products.productNameEN as nvarchar(MAX)), ''), 
                         products.productName) AS productName, questions.questionId, ISNULL(NULLIF (questions.questionTextEN, ''), questions.questionText) AS questionText, ISNULL(NULLIF (productsSurveys_1.answerEN, ''), 
                         productsSurveys_1.answer) AS answer, products.productId, brands.brandId, brands.manufacturerId, ISNULL(NULLIF (manufacturers.manufacturerNameEN, ''), manufacturers.manufacturerName) 
                         AS manufacturerName, ISNULL(NULLIF (brands.brandNameEN, ''), brands.brandName) AS brandName, visitDetails_1.endTime, Perio.periodNameEN,Perio.periodId,
                             (SELECT        COUNT(DISTINCT visits.visitId) AS Expr1
                                FROM            outlets INNER JOIN
                                                         visits ON outlets.outletId = visits.outletId INNER JOIN
                                                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                                                         districts ON outlets.districtId = districts.districtId INNER JOIN
                                                         regions ON districts.regionId = regions.regionId INNER JOIN
                                                         cities ON regions.cityId = cities.cityId INNER JOIN
                                                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                                                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                                                         productsSurveys ON visits.visitId = productsSurveys.visitId INNER JOIN
                                                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER Join
														 campaignsVisits ON campaignsVisits.visitId=visits.visitId Inner join
														 campaigns On campaigns.campaignId=campaignsVisits.campaignId
														 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
                                WHERE        (@outletId = - 99 OR
                                                         outlets.outletId = @outletId) AND
														((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL)) 
														 AND (@outletTypeId = - 99 OR
                                                         outlets.outletTypeId = @outletTypeId) AND (@districtId = - 99 OR
                                                         outlets.districtId = @districtId) AND (@regionId = - 99 OR
                                                         regions.regionId = @regionId) AND (@cityId = - 99 OR
                                                         cities.cityId = @cityId) AND (visitDetails.statusId = 3) AND (productsQuestions.productId = prodQ.productId) AND 
                                                         (productsQuestions.questionId = @QuestionId)
														 ---------------------------------------------------------New
														 AND
														 (@fromScheduleId=-99 OR (visits.scheduleId = sc1.scheduleId)) AND
														 (@fromPeriodId=-99 OR (periods.periodId=Perio.periodId)) AND
														 (@startDate='09/09/1900' OR visitdetails_1.endTime>=@startDate) AND
														 (@endDate='09/09/1900' OR visitdetails_1.endTime<=@endDate)
														 ) AS OutletCount, campaignsProducts.campaignId, ISNULL(NULLIF (campaigns.campaignNameEN, ''), campaigns.campaignName) 
                         AS campaignName
FROM            productsSurveys AS productsSurveys_1 INNER JOIN
                         productsQuestions AS prodQ ON productsSurveys_1.surveyQuestionId = prodQ.surveyQuestionId INNER JOIN
                         products ON prodQ.productId = products.productId INNER JOIN
                         visits AS visits_1 ON productsSurveys_1.visitId = visits_1.visitId INNER JOIN
                         visitDetails AS visitDetails_1 ON visits_1.visitId = visitDetails_1.visitId INNER JOIN
                         outlets AS outlets_1 ON visits_1.outletId = outlets_1.outletId INNER JOIN
                         districts AS districts_1 ON outlets_1.districtId = districts_1.districtId INNER JOIN
                         regions AS regions_1 ON districts_1.regionId = regions_1.regionId INNER JOIN
                         cities AS cities_1 ON regions_1.cityId = cities_1.cityId INNER JOIN
                         questions ON prodQ.questionId = questions.questionId INNER JOIN
                         schedules AS sc1 ON visits_1.scheduleId = sc1.scheduleId INNER JOIN
                         monthes AS monthes_1 ON sc1.monthNo = monthes_1.monthNo INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         categories ON products.categoryId = categories.categoryId INNER JOIN
                         packs ON products.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         classifications ON categories.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId INNER JOIN
                         manufacturers ON manufacturers.manufacturerId = brands.manufacturerId INNER JOIN
                         campaignsProducts ON products.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
                         LEFT OUTER JOIN periods as Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails_1.endTime AND Perio.toDate >= visitDetails_1.endTime
WHERE        (visitDetails_1.statusId = 3) AND 

((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL)) AND 
(@outletTypeId = -99 OR outlets_1.outletTypeId = @outletTypeId) AND 
(@outletId = -99 OR outlets_1.outletId = @outletId) 
						 ----------------Periods and dates
						 AND 
						 (@fromScheduleId = -99 OR visits_1.scheduleId >= @fromScheduleId) AND 
						 (@toScheduleId = -99 OR visits_1.scheduleId <= @toScheduleId) AND 
						(@fromPeriodId=-99 Or Perio.periodId>=@fromPeriodId) AND
						(@toPeriodId=-99 Or Perio.periodId<=@toPeriodId) AND
						(@startDate='09/09/1900' OR visitdetails_1.endTime>=@startDate) AND
						(@endDate='09/09/1900' OR visitdetails_1.endTime<=@endDate) AND
						----------------Periods and dates
						 (@manufacturerId = '-99' OR
                         brands.manufacturerId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_2)) AND (@brandId = '-99' OR
                         products.brandId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_1)) AND (@productId = '-99' OR
                         products.productId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@productId) AS rpt_FnSplit_3)) AND (@categoryId = -99 OR
                         products.categoryId = @categoryId) AND (@classificationId = - 99 OR
                         categories.classificationId = @classificationId) AND (@packUseId = -99 OR
                         packs.packUseId = @packUseId) AND (@segmentId = -99 OR
                         classifications.segmentId = @segmentId) AND (@industryId = -99 OR
                         industries.industryId = @industryId) AND (productsSurveys_1.answer = @answer) 
GROUP BY regions_1.cityId, cities_1.cityName, cities_1.cityNameEN, districts_1.regionId, regions_1.regionName, regions_1.regionNameEN, outlets_1.districtId, districts_1.districtName, districts_1.districtNameEN, 
                         visits_1.outletId, outlets_1.outletName, outlets_1.outletNameEN, prodQ.productId, sc1.scheduleId, sc1.monthNo, monthes_1.monthName, monthes_1.monthNameEN, sc1.year, products.productNameEN, 
                         products.productName, questions.questionId, questions.questionText, questions.questionTextEN, productsSurveys_1.answer, productsSurveys_1.answerEN, brands.brandId, brands.manufacturerId, 
                         manufacturers.manufacturerName, manufacturers.manufacturerNameEN, brands.brandName, brands.brandNameEN, visitDetails_1.endTime, visits_1.visitId, campaignsProducts.campaignId, 
                         campaigns.campaignName, campaigns.campaignNameEN, products.productId, Perio.periodNameEN,Perio.periodId,outlets_1.chainId
HAVING        (@cityId = -99 OR
                         regions_1.cityId = @cityId) AND (@regionId = -99 OR
                         districts_1.regionId = @regionId) AND (@districtId = -99 OR
                         outlets_1.districtId = @districtId) AND (@questionId = -99 OR
                         questions.questionId = @questionId) AND (@campaignId = -99 OR
                         campaignsProducts.campaignId = @campaignId)						 
END

GO

