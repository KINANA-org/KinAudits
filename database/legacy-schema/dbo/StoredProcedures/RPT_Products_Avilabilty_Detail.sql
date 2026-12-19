






CREATE PROCEDURE [dbo].[RPT_Products_Avilabilty_Detail]
@campaignId					int,
@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@answer                   nvarchar(Max),
@fromScheduleId		int,
@toScheduleId		int,
@brandId			varchar(MAX),
@classificationId	int,
@categoryId			int,
@manufacturerId		varchar(MAX),
@packUseId		int,
@productId			varchar(MAX),
@segmentId			int,
@industryId			int,
@questionId			Varchar(255),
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
select * 
from(
select distinct vis.visitId , VD.endTime, VD.statusId, outlets.outletId,
ISNULL(NULLIF(CAST(outlets.outletNameEn as nvarchar),''), outlets.outletName) as outletName, outlets.districtId,
ISNULL(NULLIF(CAST(districts.districtNameEN as nvarchar), ''), districts.districtName)   as districtName,   
ISNULL(NULLIF(CAST(regions.regionNameEn as nvarchar), ''), regions.regionName)  AS regionName, regions.cityId, 
ISNULL(NULLIF(CAST(cities.cityNameEn as nvarchar),''),cities.cityName) AS cityName, schedules.scheduleId, schedules.monthNo, 
ISNULL(NULLIF(CAST(monthes.monthNameEn as nvarchar),''),monthes.monthName) as monthName, 
schedules.year,Pr1.productId,
ISNULL(NULLIF (CAST(Pr1.productNameEn as nvarchar(MAX)),''),Pr1.productName) As productName, brands.manufacturerId,
ISNULL(NULLIF(CAST(manufacturers.manufacturerNameEn as nvarchar),''),manufacturers.manufacturerName) AS manufacturerName ,brands.brandId,
ISNULL(NULLIF(CAST(brands.brandNameEn as nvarchar(MAX)),''),brands.brandName) as brandName,                         
isNull((SELECT        productsSurveys.answer 
FROM            productsSurveys  INNER JOIN
                                                         productsQuestions  ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId
 WHERE        (productsQuestions.questionId = @questionId1) AND 
              (productsQuestions.productId  = Pr1.productId) and (productsSurveys.visitId=VD.visitId) ),N'لا') as warmShelf
,

isNull( (SELECT        productsSurveys.answer 
FROM            productsSurveys  INNER JOIN
                                                         productsQuestions  ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId
 WHERE        (productsQuestions.questionId = @questionId2) AND 
              (productsQuestions.productId  = Pr1.productId) and (productsSurveys.visitId=VD.visitId) ),N'لا')as coldShelf,

					(SELECT  COUNT(DISTINCT visits.visitId) AS Expr1
					FROM            outlets INNER JOIN
											 visits ON outlets.outletId = visits.outletId INNER JOIN
											 visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
											 districts ON outlets.districtId = districts.districtId INNER JOIN
											 regions ON districts.regionId = regions.regionId INNER JOIN
											 cities ON regions.cityId = cities.cityId INNER JOIN
											 productsSurveys ON visits.visitId = productsSurveys .visitId INNER JOIN
											 productsQuestions ON productsSurveys .surveyQuestionId = productsQuestions .surveyQuestionId  
											 LEFT OUTER JOIN periods perio ON perio.campaignId = campaigns.campaignId AND Perio.fromDate <= VD.endTime AND Perio.toDate >= VD.endTime
					WHERE        (visitDetails.statusId = 3)
								AND (@districtId=-99 OR districts.districtId = @districtId) 
								AND (@regionId=-99 or regions.regionId = @regionId) 
								AND (@cityId=-99 Or cities.cityId = @cityId)
								And productsQuestions.productId=prodQ.productId
								and productsQuestions.questionId in(@questionId1,@questionId2)
								AND
								(@fromScheduleId=-99 OR schedules.scheduleId >= @fromScheduleId) AND (@toScheduleId=-99 OR schedules.scheduleId <= @toScheduleId) AND 
								(@fromPeriodId=-99 OR perio.periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR perio.periodId<=@toPeriodId) AND
								(@startDate='09/09/1900' Or VD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR VD.endTime<=@endDate)
					) OutletCount,perio.periodId,perio.periodNameEN


FROM            visitDetails AS VD INNER JOIN
                         visits vis ON VD.visitId = vis.visitId INNER JOIN
                         outlets ON vis.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON vis.scheduleId = schedules.scheduleId INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo 
						 Inner join productsSurveys as productsSurveys1 ON vis.visitId=productsSurveys1.visitId
						 Inner Join productsQuestions as prodQ On productsSurveys1.surveyQuestionId=prodQ.surveyQuestionId
						 Inner Join products as Pr1 On prodQ.productId=Pr1.productId
						 Inner Join questions ON prodQ.questionId = questions.questionId
						 Inner Join brands On Pr1.brandId=brands.brandId
						 Inner Join categories On Pr1.categoryId=categories.categoryId
						 Inner Join packs On Pr1.packId=packs.packId 
						 Inner Join packSizeUnits On packs.sizeUnitId =packSizeUnits.sizeUnitId
						 Inner Join packUses On packs.packUseId =packUses.packUseId
						 Inner Join packTypes On packs.packTypeId=packTypes.packTypeId
                         Inner Join classifications ON categories.classificationId = classifications.classificationId INNER JOIN
                         segments ON segments.segmentId = classifications.segmentId INNER JOIN
						 industries On segments.industryId=industries.industryId
						 Inner Join manufacturers On brands.manufacturerId=manufacturers.manufacturerId Inner Join
						 campaignsProducts ON Pr1.productId = campaignsProducts.productId INNER JOIN
                         campaigns ON campaignsProducts.campaignId = campaigns.campaignId 
						 LEFT OUTER JOIN periods perio ON perio.campaignId = campaigns.campaignId AND Perio.fromDate <= VD.endTime AND Perio.toDate >= VD.endTime
 
WHERE        (vd.statusId = 3) AND 
(@OutletID = - 99 OR outlets.outletId = @OutletID) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND
(@outletTypeId = - 99 OR outlets.outletTypeId = @outletTypeId) AND 
(@districtId = - 99 OR outlets.districtId = @districtId) AND 
(@regionId = - 99 OR regions.regionId = @regionId) AND 
(@cityId = - 99 OR regions.cityId = @cityId) AND 
(@manufacturerId = '-99' OR brands.manufacturerId IN (SELECT Value FROM dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_1)) AND
(@brandId='-99' OR brands.brandId IN (SELECT Value FROM dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_1)) AND
(@categoryId=-99 Or categories.categoryId=@categoryId) AND
(@classificationId = - 99 OR categories.classificationId = @classificationId) AND
(@packUseId=-99 Or packUses.packUseId=@packUseId) AND
(@productId='-99' OR Pr1.productId IN (SELECT Value FROM dbo.rpt_FnSplit(@productId) AS rpt_FnSplit_1)) AND
(@segmentId = - 99 OR classifications.segmentId = @segmentId) AND
(@industryId=-99 Or industries.industryId=@industryId) AND
(@campaignId=-99 OR campaigns.campaignId=@campaignId) AND
(@fromScheduleId=-99 OR schedules.scheduleId >= @fromScheduleId) AND (@toScheduleId=-99 OR schedules.scheduleId <= @toScheduleId) AND 
(@fromPeriodId=-99 OR perio.periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' Or VD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR VD.endTime<=@endDate)
) as derivedTable
where 
(derivedTable.warmShelf = @Answer OR derivedTable.coldShelf=@Answer ) AND
((@Answer = N'نعم') OR (derivedTable.warmShelf = derivedTable.coldShelf)) 
END

GO

