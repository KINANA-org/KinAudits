



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Brands_Percent_Detail]
@campaignId				int,
@cityId					int,
@regionId				int,
@districtId				int,
@outletTypeId			int,
@chainId				int,
@outletId				int,
@manufacturerId         varchar(255),
@brandId				varchar(255),
@questionId				varchar(255),
@fromScheduleId         int,
@toScheduleId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				Datetime,
@endDate				Datetime
AS
BEGIN
DECLARE 
@questionId1 nvarchar(50),
@questionId2 nvarchar(50),
@CommaIndex int
SELECT @CommaIndex=CHARINDEX ( ',',@questionId);  
SELECT @questionId1 = SUBSTRING(@questionId, 0, @CommaIndex);  
SELECT @questionId2 = SUBSTRING(@questionId, @CommaIndex+1,len(@questionId));

SELECT        
brandsQuestions.questionId, 
ISNULL(NULLIF(CAST(questions.questionTextEn as nvarchar),''),questions.questionShortText) as questionName, questions.questionTypeId, 
visitDetails.endTime, 
SUM(CAST(brandsSurveys.answer as float)) as answer1, brandsQuestions.brandId, 
ISNULL(NULLIF(CAST(outlets.outletNameEn as nvarchar),''),outlets.outletName) as outletName, 
ISNULL(NULLIF(CAST(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName, 
ISNULL(NULLIF(CAST(regions.regionNameEn as nvarchar),''),regions.regionName) as regionName, 
ISNULL(NULLIF(CAST(cities.cityNameEn as nvarchar),''),cities.cityName) as cityName,
ISNULL(NULLIF(CAST(BR01.brandNameEn as nvarchar),''),BR01.brandName) as brandName, VS.outletId, regions.regionId, regions.cityId, schedules.year,monthes.monthNameEN,
districts.districtId, schedules.scheduleId,Perio.periodId, Perio.periodNameEN,manufacturers.manufacturerId,manufacturers.manufacturerNameEN  as manufacturerName,questions.questionTextEN as Question1,
(SELECT        questionTextEN
                                FROM            questions
                                WHERE        (questionId = @questionId1)) AS questionName2,
(SELECT        SUM(CAST(brandsSurveys.answer AS float)) AS Expr1
                                 FROM            brandsSurveys INNER JOIN
                                                           brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId
                                 WHERE        (brandsQuestions.brandId = BR01.brandId) AND (brandsSurveys.visitId = VS.visitId) AND (brandsQuestions.questionId = @questionId1) AND (brandsSurveys.answer IS NOT NULL))
                         AS Answer2
						 
						 
						 FROM            questions INNER JOIN
                         brandsQuestions ON questions.questionId = brandsQuestions.questionId INNER JOIN
                         brandsSurveys ON brandsQuestions.surveyQuestionId = brandsSurveys.surveyQuestionId INNER JOIN
                         visits VS ON brandsSurveys.visitId = VS.visitId INNER JOIN
                         visitDetails ON VS.visitId = visitDetails.visitId INNER JOIN
                         outlets ON VS.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         brands BR01 ON brandsQuestions.brandId = BR01.brandId INNER JOIN
						 manufacturers ON BR01.manufacturerId=manufacturers.manufacturerId INNER JOIN
                         schedules ON VS.scheduleId = schedules.scheduleId Inner Join
						 monthes ON schedules.monthNo=monthes.monthNo INNER Join
						 campaignsBrands On BR01.brandId=campaignsBrands.brandId Inner Join
						 campaigns On campaignsBrands.campaignId=campaigns.campaignId 
						 LEFT OUTER JOIN periods as Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails.endTime AND Perio.toDate >= visitDetails.endTime
Where        
(campaigns.campaignId=@campaignId) AND
(@cityId = -99 OR regions.cityId = @cityId) AND 
(@regionId = -99 OR districts.regionId = @regionId) AND 
(@districtId = -99 OR outlets.districtId = @districtId) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND 
(@outletTypeId = -99 OR outlets.outletTypeId = @outletTypeId) AND
(@outletId=-99 OR outlets.outletId=@outletId ) AND
(VS.outletId=outlets.outletId) and
(@fromScheduleId=-99 Or VS.scheduleId >= @fromscheduleId) AND 
(@toScheduleId=-99 OR  VS.scheduleId <= @toScheduleId) AND 
(@fromPeriodId=-99 OR Perio.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR Perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
(@manufacturerId='-99' or BR01.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerId))) AND
(@brandId = '-99' OR BR01.brandId IN (SELECT Value FROM rpt_FnSplit(@brandId))) AND 
(brandsQuestions.questionId =@questionId2)

GROUP BY brandsQuestions.questionId, questions.questionTextEN,questions.questionShortText, questions.questionTypeId, visitDetails.endTime, brandsQuestions.brandId, VS.visitId,
                         outlets.outletName,outlets.outletNameEN, districts.districtName, districts.districtNameEN , regions.regionName, regions.regionNameEN , cities.cityName , cities.cityNameEN , BR01.brandName , BR01.brandNameEN , VS.outletId, regions.regionId, regions.cityId, 
                         districts.districtId, schedules.scheduleId,campaigns.campaignId,Perio.periodId,Perio.periodNameEN,districts.regionId,outlets.districtId,outlets.chainId,outlets.outletId,
						 outlets.outletTypeId,VS.scheduleId,BR01.manufacturerId,BR01.brandId,brandsQuestions.questionId,schedules.year,monthes.monthNameEN,manufacturers.manufacturerNameEN,manufacturers.manufacturerId




END

GO

