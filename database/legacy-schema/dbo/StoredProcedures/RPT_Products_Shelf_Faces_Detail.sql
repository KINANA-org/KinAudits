





CREATE PROCEDURE [dbo].[RPT_Products_Shelf_Faces_Detail]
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
@packUseId		int,
@segmentId			int,
@industryId			int,
@questionId			Varchar(255)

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
SELECT        brands.brandName + ' ' + cat.categoryName + ' ' + CONVERT(nvarchar, packs.packSize) + ' ' + packSizeUnits.sizeUnitName + ' ' + packTypes.packTypeName AS productName, VD.endTime, VD.statusId, 
                         OU.outletId, OU.outletName, OU.districtId, districts.districtName, districts.regionId, regions.regionName, regions.cityId, cities.cityName, SC.scheduleId, SC.monthNo, monthes.monthName, SC.year, MC.productId, 
                         questions.questionId, questions.questionText,
                             (SELECT        CAST(productsSurveys.answer AS float) AS EXPR1
                               FROM            productsSurveys INNER JOIN
                                                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                                                         visits ON productsSurveys.visitId = visits.visitId
                               WHERE        (productsQuestions.questionId = @questionId2) AND (visits.scheduleId = VS.scheduleId) AND (productsQuestions.productId = MC.productId) AND (visits.visitId = VS.visitId)) AS Q1,
                             (SELECT        CONVERT(float, productsSurveys_1.answer) AS EXPR1
                               FROM            productsSurveys AS productsSurveys_1 INNER JOIN
                                                         productsQuestions AS productsQuestions_2 ON productsSurveys_1.surveyQuestionId = productsQuestions_2.surveyQuestionId INNER JOIN
                                                         visits AS visits_1 ON productsSurveys_1.visitId = visits_1.visitId
                               WHERE        (productsQuestions_2.questionId = @questionId1) AND (visits_1.scheduleId = VS.scheduleId) AND (productsQuestions_2.productId = MC.productId) AND (visits_1.visitId = VS.visitId)) AS Q2, 
                         brands.manufacturerId, brands.brandId, manufacturers.manufacturerName, brands.brandName, VS.visitId, campaignsProducts.campaignProductId
FROM            visitDetails AS VD INNER JOIN
                         visits AS VS ON VD.visitId = VS.visitId INNER JOIN
                         outlets AS OU ON VS.outletId = OU.outletId INNER JOIN
                         districts ON OU.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules AS SC ON VS.scheduleId = SC.scheduleId INNER JOIN
                         monthes ON SC.monthNo = monthes.monthNo INNER JOIN
                         productsSurveys AS manufacturersSurveys_1 ON VS.visitId = manufacturersSurveys_1.visitId INNER JOIN
                         productsQuestions AS productsQuestions_1 ON manufacturersSurveys_1.surveyQuestionId = productsQuestions_1.surveyQuestionId INNER JOIN
                         products AS MC ON productsQuestions_1.productId = MC.productId INNER JOIN
                         questions ON productsQuestions_1.questionId = questions.questionId INNER JOIN
                         brands ON MC.brandId = brands.brandId INNER JOIN
                         categories AS cat ON MC.categoryId = cat.categoryId INNER JOIN
                         packs ON MC.packId = packs.packId INNER JOIN
                         packSizeUnits ON packs.sizeUnitId = packSizeUnits.sizeUnitId INNER JOIN
                         packTypes ON packs.packTypeId = packTypes.packTypeId INNER JOIN
                         classifications ON cat.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
                         industries ON segments.industryId = industries.industryId INNER JOIN
                         manufacturers ON manufacturers.manufacturerId = brands.manufacturerId INNER JOIN
                         campaignsProducts ON MC.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId
                         
WHERE        
(@campaignId=-99 OR campaignsProducts.campaignId=@campaignId) AND
(@cityId = - 99 OR regions.cityId = @cityId) AND 
(@regionId = - 99 OR districts.regionId = @regionId) AND 
(@districtId = - 99 OR OU.districtId = @districtId) AND 
(@chainId = - 99 OR OU.chainId = @chainId) AND 
(@outletTypeId = - 99 OR OU.outletTypeId = @outletTypeId) AND 
(@outletId = - 99 OR OU.outletId = @outletId) AND 
(VS.scheduleId >= @fromscheduleId) AND (VS.scheduleId <= @toscheduleId) AND 
(@manufacturerId = '-99' OR brands.manufacturerId IN (SELECT Value FROM dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_2)) AND 
(@brandId = '-99' OR MC.brandId IN (SELECT Value FROM dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_1)) AND 
(@classificationId = - 99 OR cat.classificationId = @classificationId) AND 
(@categoryId = - 99 OR MC.categoryId = @categoryId) AND 
(@productId=-99 Or MC.productId IN (Select Value from rpt_FnSplit(@productId))) AND
(@packUseId = - 99 OR packs.packUseId = @packUseId) AND 
(@segmentId = - 99 OR classifications.segmentId = @segmentId) AND (@industryId = - 99 OR
industries.industryId = @industryId) AND (questions.questionId = 42 OR
questions.questionId = @questionId1)
ORDER BY MC.productId, VD.endTime
END

GO

