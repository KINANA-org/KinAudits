




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Product_Percent_Detail] 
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
@questionId			varchar(255),
@fromPeriodId			int,
@toPeriodId				int,
@startDate				DateTime,
@endDate				DateTime
AS
BEGIN

DECLARE 
@questionId1 nvarchar(50),
@questionId2 nvarchar(50),
@CommaIndex int
SELECT @CommaIndex=CHARINDEX ( ',',@questionId);  
SELECT @questionId1 = SUBSTRING(@questionId, 0, @CommaIndex);  
SELECT @questionId2 = SUBSTRING(@questionId, @CommaIndex+1,len(@questionId));

SELECT        regions.cityId, ISNULL(NULLIF (CAST(cities.cityNameEN as nvarchar), ''), cities.cityName) AS cityName, 
			  districts.regionId, ISNULL(NULLIF (CAST(regions.regionNameEN as nvarchar), ''), regions.regionName) AS regionName, 
			  outlets.districtId, ISNULL(NULLIF (CAST(districts.districtNameEN as nvarchar), ''), districts.districtName) AS districtName, 
			  VS.outletId, ISNULL(NULLIF (CAST(outlets.outletNameEN as nvarchar), ''), outlets.outletName) AS outletName, visitDetails.endTime, 
              schedules.scheduleId, schedules.monthNo, ISNULL(NULLIF (CAST(monthes.monthNameEN as nvarchar), ''), monthes.monthName) AS monthName, schedules.year, 
			  ISNULL(NULLIF (CAST(Prod.productNameEn as nvarchar(MAX)), ''), Prod.productName) 
                         AS productName, Prod.productId, questions.questionId, ISNULL(NULLIF (CAST(questions.questionTextEN as nvarchar), ''), questions.questionText) AS question1, 
						 brands.manufacturerId, brands.brandId, ISNULL(NULLIF (CAST(manufacturers.manufacturerNameEN as nvarchar), ''), manufacturers.manufacturerName) AS manufacturerName, ISNULL(NULLIF (CAST(brands.brandNameEN as nvarchar), 
                         ''), brands.brandName) AS brandName,
                             (SELECT        questionTextEN
                                FROM            questions
                                WHERE        (questionId = @questionId1)) AS questionName2 ,SUM(CAST(productsSurveys.answer AS float)) AS answer1
								, (SELECT        SUM(CAST(productsSurveys.answer AS float)) AS Expr1
                                 FROM            productsSurveys INNER JOIN
                                                           productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId
                                 WHERE        (productsQuestions.productId = Prod.productId) AND (productsSurveys.visitId = VS.visitId) AND (productsQuestions.questionId = @questionId1) AND (productsSurveys.answer IS NOT NULL))
                         AS Answer2,periods.periodId,periods.periodNameEN
FROM            productsSurveys INNER JOIN
                         productsQuestions   ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         products AS Prod ON productsQuestions.productId = Prod.productId INNER JOIN
                         visits AS VS ON productsSurveys.visitId = VS.visitId INNER JOIN
                         visitDetails ON VS.visitId = visitDetails.visitId INNER JOIN
                         outlets ON VS.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         questions ON productsQuestions.questionId = questions.questionId INNER JOIN
                         schedules ON VS.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                         brands ON Prod.brandId = brands.brandId INNER JOIN
                         categories ON Prod.categoryId = categories.categoryId INNER JOIN
                         packs ON Prod.packId = packs.packId INNER JOIN
                         classifications ON categories.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId INNER JOIN
                         manufacturers ON manufacturers.manufacturerId = brands.manufacturerId INNER JOIN
                         campaignsProducts ON Prod.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
WHERE        (visitDetails.statusId = 3) AND (@cityId = - 99 OR
                         regions.cityId = @cityId) AND 
						 (@regionId = - 99 OR districts.regionId = @regionId) AND (@districtId = - 99 OR
                         outlets.districtId = @districtId) AND (@chainId = - 99 OR
                         outlets.chainId = @chainId) AND (@outletTypeId = - 99 OR
                         outlets.outletTypeId = @outletTypeId) AND (@outletId = - 99 OR
                         outlets.outletId = @outletId) AND (VS.scheduleId >= @fromscheduleId) AND (VS.scheduleId <= @toscheduleId) AND (@manufacturerId = '-99' OR
                         brands.manufacturerId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_3)) AND (@brandId = '-99' OR
                         Prod.brandId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_2)) AND (@productId = '-99' OR
                         Prod.productId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@productId) AS rpt_FnSplit_1)) AND (@categoryId = - 99 OR
                         Prod.categoryId = @categoryId) AND (@packUseId = - 99 OR
                         packs.packUseId = @packUseId) AND (@industryId = - 99 OR
                         industries.industryId = @industryId) AND (@segmentId = - 99 OR
                         classifications.segmentId = @segmentId) AND (@campaignId = - 99 OR
                         campaignsProducts.campaignId = @campaignId) AND (productsQuestions.questionId = @questionId2) AND 
						 (@fromScheduleId=-99 OR VS.scheduleId >= @fromscheduleId) AND 
(@toscheduleId=-99 OR VS.scheduleId <= @toscheduleId) AND 
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)
Group By
regions.cityId, cities.cityNameEN,cities.cityName, districts.regionId,regions.regionNameEN, regions.regionName
, outlets.districtId,districts.districtNameEN, districts.districtName,VS.outletId,outlets.outletNameEN,outlets.outletName, visitDetails.endTime, 
schedules.scheduleId, schedules.monthNo,monthes.monthNameEN,monthes.monthName, schedules.year,Prod.productName, Prod.productNameEN
                         , Prod.productId, questions.questionId,questions.questionTextEN, questions.questionText, 
						 brands.manufacturerId, brands.brandId,manufacturers.manufacturerNameEN,manufacturers.manufacturerName,brands.brandNameEN, 
                         brands.brandName,VS.visitId,periods.periodId,periods.periodNameEN
END

GO

