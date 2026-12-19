





CREATE PROCEDURE [dbo].[RPT_Products_ShelfFaces_All]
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
@classsificationId	int,
@categoryId			int,
@manufactureId		varchar(MAX),
@packtypeId			int,
@packUseId			int,
@packId				int,
@segmentId			int,
@industryId			int

AS
BEGIN     

SELECT      brands.brandName + ' ' + cat.categoryName + ' ' + CONVERT(nvarchar, 
                         packs.packSize) + ' ' + packSizeUnits.sizeUnitName + ' ' + packTypes.packTypeName AS productName,  VD.endTime, VD.statusId, OU.outletId, OU.outletName, OU.districtId, districts.districtName, districts.regionId, regions.regionName, regions.cityId, 
                         cities.cityName, SC.scheduleId, SC.monthNo, monthes.monthName, SC.year, MC.productId , 
                         questions.questionId, questions.questionText,
(
SELECT        CAST(productsSurveys.answer as float) as EXPR1
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = 42) and visits.scheduleId=VS.scheduleId and productsQuestions.productId=MC.productId  and visits.visitId=VS.visitId

) AS Q1,
(
SELECT        CONVERT(float , productsSurveys.answer) as EXPR1
FROM            productsSurveys INNER JOIN
                         productsQuestions ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId INNER JOIN
                         visits ON productsSurveys.visitId = visits.visitId
WHERE        (productsQuestions.questionId = 46) and visits.scheduleId=VS.scheduleId and productsQuestions.productId=MC.productId  and visits.visitId=VS.visitId

) AS Q2,
brands.manufacturerId,brands.brandId,manufacturers.manufacturerName,brands.brandName,VS.visitId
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
Where
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR OU.districtId = @districtId) AND 
((@chainId = -99 OR OU.chainId = @chainId) OR (@chainId = -88 AND OU.chainId IS NOT NULL) OR (@chainId = -77 AND OU.chainId IS NULL)) AND
(@outletTypeId = -99 OR OU.outletTypeId = @outletTypeId) AND 
(@outletId=-99 OR OU.outletId=@outletId ) AND
(VS.scheduleId >= @fromscheduleId) AND 
(VS.scheduleId <= @toScheduleId) AND 
(@manufactureId='-99' or brands.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufactureId))) AND
(@brandId = '-99' OR MC.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(@classsificationId=-99 Or cat.classificationId=@classsificationId) AND
(@categoryId = -99 OR MC.categoryId = @categoryId) AND 
(@packtypeId = -99 OR packTypes.packTypeId = @packtypeId) AND 
(@packUseId = -99 OR packs.packUseId = @packUseId) AND 
(@packId = -99 OR packs.packId = @packId) AND 
(@segmentId = - 99 OR classifications.segmentId = @segmentId) AND
(@industryId=-99 or industries.industryId=@industryId)
and (questions.questionId = 42 or questions.questionId=46) -- added at 12/11/2016 -to resolve the issue of cold shelf

ORDER BY MC.productId , VD.endTime
END

GO

