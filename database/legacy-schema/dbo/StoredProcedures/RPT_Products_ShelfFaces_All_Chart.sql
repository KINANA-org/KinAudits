





CREATE PROCEDURE [dbo].[RPT_Products_ShelfFaces_All_Chart]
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
@classificationId	int,
@categoryId			int,
@manufacturerId		varchar(MAX),
@productId			varchar(MAX),
@packUseId			int,
@segmentId			int,
@industryId			int,
@questionId			varchar(255),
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
SELECT Distinct   ISNULL(NULLIF(Cast( MC.productNameEN as nvarchar),''),MC.productName) AS productName,  VD.endTime, VD.statusId, OU.outletId, OU.outletName, OU.districtId, districts.districtName, districts.regionId, regions.regionName, regions.cityId, 
                         cities.cityName, SC.scheduleId, SC.monthNo, monthes.monthNameEN as monthName, SC.year, MC.productId , Mc.productNameEN,--questions.questionId, questions.questionTextEN,
                         
(
SELECT        CAST(productsSurveys.answer as float) as EXPR1
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = @questionId1)and productsQuestions.productId=MC.productId  and visits.visitId=VS.visitId

) AS Q1,
(
SELECT        CONVERT(float , productsSurveys.answer) as EXPR1
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = @questionId2) and productsQuestions.productId=MC.productId  and visits.visitId=VS.visitId

) AS Q2,
brands.manufacturerId,brands.brandId,manufacturers.manufacturerNameEN as manufacturerName,brands.brandNameEN as brandName,VS.visitId,periods.periodId,periods.periodNameEN
FROM            visitDetails AS VD INNER JOIN
                         visits  as VS ON VD.visitId = VS.visitId INNER JOIN
                         outlets as OU ON VS.outletId = OU.outletId INNER JOIN
                         districts ON OU.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules SC ON VS.scheduleId = SC.scheduleId INNER JOIN
                         monthes ON SC.monthNo = monthes.monthNo INNER JOIN
                         productsSurveys AS manufacturersSurveys_1 ON VS.visitId = manufacturersSurveys_1.visitId INNER JOIN
                         productsQuestions AS productsQuestions_1 ON manufacturersSurveys_1.surveyQuestionId = productsQuestions_1.surveyQuestionId INNER JOIN
                         products  AS MC ON productsQuestions_1.productId = MC.productId  INNER JOIN
                         questions ON productsQuestions_1.questionId = questions.questionId Inner Join
                         brands ON MC.brandId = brands.brandId INNER JOIN
                         categories cat ON MC.categoryId = cat.categoryId INNER JOIN
                         packs ON MC.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId
                         Inner Join classifications ON cat.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
						 industries On segments.industryId=industries.industryId
						 Inner Join manufacturers On brands.manufacturerId=manufacturers.manufacturerId Inner Join
						 campaignsProducts ON MC.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= VD.endTime AND periods.toDate >= VD.endTime
Where
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU.districtId = @districtId) AND 
((@chainId = -99 OR OU.chainId = @chainId) OR (@chainId = -88 AND OU.chainId IS NOT NULL) OR (@chainId = -77 AND OU.chainId IS NULL)) AND
(@outletTypeId = -99 OR OU.outletTypeId = @outletTypeId) AND 
(@outletId=-99 OR OU.outletId=@outletId ) AND
(@manufacturerId='-99' or brands.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR MC.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(@classificationId=-99 Or cat.classificationId=@classificationId) AND
(@categoryId = -99 OR MC.categoryId = @categoryId) AND 
(@productId='-99' Or MC.productId In (Select Value from rpt_FnSplit(@productId))) and
(@packUseId = -99 OR packs.packUseId = @packUseId) AND 
(@segmentId = - 99 OR classifications.segmentId = @segmentId) AND
(@industryId=-99 or industries.industryId=@industryId)
and (questions.questionId = @questionId1 or questions.questionId=@questionId2) -- added at 12/11/2016 -to resolve the issue of cold shelf
AND
(@fromScheduleId=-99 OR VS.scheduleId >= @fromscheduleId) AND 
(@toscheduleId=-99 OR VS.scheduleId <= @toscheduleId) AND 
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR VD.endTime>=@startDate) AND
(@endDate='09-09/1900' OR VD.endTime<=@endDate)
ORDER BY MC.productId , VD.endTime
END

GO

