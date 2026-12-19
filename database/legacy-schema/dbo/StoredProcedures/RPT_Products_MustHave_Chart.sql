





CREATE PROCEDURE [dbo].[RPT_Products_MustHave_Chart]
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
--Top Percaentage Select
select visitId,ProductCount,productMustHaveCount,ROUND((MainTable.productMustHaveCount / MainTable.productCount),2) as MustHavePercentage,
IIF((MainTable.productMustHaveCount / MainTable.productCount)<=0.249 ,'0 - 25%',IIF((MainTable.productMustHaveCount / MainTable.productCount)<=0.499,'25% - 50%',IIF((MainTable.productMustHaveCount / MainTable.productCount)<= 0.749,'50% - 75%',IIF((MainTable.productMustHaveCount / MainTable.productCount)<= 0.999,'75% - 99%',IIF((MainTable.productMustHaveCount / MainTable.productCount)= 1,'100%',''))))) as MustHaveRange

from
(--main Select
select visitId,
CAST((select count(DISTINCT productId) from productsQuestions subProdQs inner join productsSurveys subProdSurv on subProdSurv.surveyQuestionId=subProdQs.surveyQuestionId and subProdSurv.visitId=derivedTable.visitId and subProdQs.questionId in (@questionId1,@questionId2) and subProdQs.productId IN (SELECT Value FROM dbo.rpt_FnSplit(@productId)) and subProdSurv.answer=@answer)as float) as productMustHaveCount
,Cast((select count(*) from rpt_FnSplit(@productId)) as float)as productCount

from
(--Derived Table
select distinct vis.visitId 
-- outlets.outletId,
--ISNULL(NULLIF(Cast(outlets.outletNameEn as nvarChar),''), outlets.outletName) as outletName, outlets.districtId,
--ISNULL(NULLIF(districts.districtNameEN, ''), districts.districtName)   as districtName,   
--ISNULL(NULLIF(regions.regionNameEn, ''), regions.regionName)  AS regionName, regions.cityId, 
--ISNULL(NULLIF(cities.cityNameEn,''),cities.cityName) AS cityName

--pr1.productId,pr1.productNameEn, 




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
and prodQ.questionId in(@questionId1,@questionId2)
and productsSurveys1.answer=@answer
) 
AS  derivedTable
)As MainTable

END

GO

