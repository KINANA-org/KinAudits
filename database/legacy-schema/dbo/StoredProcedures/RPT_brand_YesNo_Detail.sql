




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_brand_YesNo_Detail] 
@campaignId				int,
@cityId					int,
@regionId				int,
@districtId				int,
@outletTypeId			int,
@chainId				int,
@outletId				int,
@manufacturerId         varchar(255),
@brandId				varchar(255),
@questionId				int,
@fromScheduleId         int,
@toScheduleId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				Datetime,
@endDate				Datetime,
@answer					nvarchar(255)
AS
BEGIN      
SELECT        DISTINCT
brandsQuestions_1.questionId,ISNULL(NULLIF(CaST(questions_1.questionTextEN as nvarchar),''), questions_1.questionTextEN) as questionText,
brandsSurveys_1.visitId, visitDetails_1.endTime,monthes_1.monthNameEN as monthName, schedules_1.year,Perio.periodNameEN as periodName,
ISNULL(NULLIF(CAST(brandsSurveys_1.answerEN as nvarchar),''), brandsSurveys_1.answerEN) as answer, 
brands_1.manufacturerId, ISNULL(NULLIF(CAST(manufacturers_1.manufacturerNameEN as nvarchar),''),manufacturers_1.manufacturerName )as manufacturerName,
brands_1.brandId,ISNULL(NULLIF(CAST( brands_1.brandNameEN as nvarchar),''), brands_1.brandName) as brandName,
campaignsBrands_1.campaignId,ISNULL(NULLIF(CAST(campaigns_1.campaignNameEN as nvarchar),''),campaigns_1.campaignName) as campaignName, 
outlets_1.outletId,ISNULL(NULLIF(CAST(outlets_1.outletNameEN as nvarchar),''),outlets_1.outletName) as outletName, outlets_1.chainId,outlets_1.outletTypeId, 
districts_1.districtId, ISNULL(NULLIF(CAST( districts_1.districtNameEN as nvarchar),''), districts_1.districtName) as districtName, 
districts_1.regionId, ISNULL(NULLIF(CAST(regions_1.regionNameEN as nvarchar),''), regions_1.regionName) as regionName, 
regions_1.cityId,ISNULL(NULLIF(CAST(cities_1.cityNameEN as nvarchar),''), cities_1.cityName) as cityName  ,
                             (SELECT        COUNT(DISTINCT visits.visitId) AS Expr1
                                FROM            outlets INNER JOIN
                                                         visits ON outlets.outletId = visits.outletId INNER JOIN
                                                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                                                         districts ON outlets.districtId = districts.districtId INNER JOIN
                                                         regions ON districts.regionId = regions.regionId INNER JOIN
                                                         cities ON regions.cityId = cities.cityId INNER JOIN
                                                         schedules ON visits.scheduleId = schedules.scheduleId INNER JOIN
                                                         monthes ON schedules.monthNo = monthes.monthNo INNER JOIN
                                                         brandsSurveys ON visits.visitId = brandsSurveys.visitId INNER JOIN
                                                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER Join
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
                                                         cities.cityId = @cityId) AND (visitDetails.statusId = 3) AND (brandsQuestions.brandId = brandsQuestions_1.brandId) AND 
                                                         (brandsQuestions.questionId = @QuestionId)And (@campaignId = -99 OR
                         campaigns.campaignId = @campaignId)
														 ---------------------------------------------------------New
														 AND
														 (@fromScheduleId=-99 OR (visits.scheduleId = schedules_1.scheduleId)) AND
														 (@fromPeriodId=-99 OR (periods.periodId=Perio.periodId)) AND
														 (@startDate='09/09/1900' OR visitdetails_1.endTime>=@startDate) AND
														 (@endDate='09/09/1900' OR visitdetails_1.endTime<=@endDate)
														 ) AS OutletCount

FROM            brandsSurveys as brandsSurveys_1 INNER JOIN
                         brandsQuestions as brandsQuestions_1 ON brandsSurveys_1.surveyQuestionId = brandsQuestions_1.surveyQuestionId INNER JOIN
                         visits as visits_1 ON brandsSurveys_1.visitId = visits_1.visitId INNER JOIN
                         visitDetails as visitDetails_1 ON visits_1.visitId = visitDetails_1.visitId INNER JOIN
                         brands as brands_1 ON brandsQuestions_1.brandId = brands_1.brandId INNER JOIN
                         campaignsBrands as campaignsBrands_1 ON brands_1.brandId = campaignsBrands_1.brandId INNER JOIN
                         campaigns as campaigns_1 ON campaignsBrands_1.campaignId = campaigns_1.campaignId INNER JOIN
                         manufacturers as manufacturers_1 ON brands_1.manufacturerId = manufacturers_1.manufacturerId INNER JOIN
                         outlets as outlets_1 ON visits_1.outletId = outlets_1.outletId INNER JOIN
                         districts as districts_1 ON outlets_1.districtId = districts_1.districtId INNER JOIN
                         regions as regions_1 ON districts_1.regionId = regions_1.regionId INNER JOIN
                         cities as cities_1 ON regions_1.cityId = cities_1.cityId INNER JOIN
                         questions as questions_1 ON brandsQuestions_1.questionId = questions_1.questionId Inner join
						 schedules as schedules_1 On visits_1.scheduleId=schedules_1.scheduleId Inner Join
						 monthes as monthes_1 On schedules_1.monthNo=monthes_1.monthNo
						 LEFT OUTER JOIN periods as Perio ON Perio.campaignId = campaigns_1.campaignId AND Perio.fromDate <= visitDetails_1.endTime AND Perio.toDate >= visitDetails_1.endTime

WHERE        (visitDetails_1.statusId = 3) AND 
((@chainId = -99 OR outlets_1.chainId = @chainId) OR (@chainId = -88 AND outlets_1.chainId IS NOT NULL) OR (@chainId = -77 AND outlets_1.chainId IS NULL)) AND 
(@outletTypeId = -99 OR outlets_1.outletTypeId = @outletTypeId) AND 
(@outletId = -99 OR outlets_1.outletId = @outletId) AND
(@questionId = -99 OR questions_1.questionId = @questionId)
						 ----------------Periods and dates
						 AND 
						 (@fromScheduleId = -99 OR visits_1.scheduleId >= @fromScheduleId) AND 
						 (@toScheduleId = -99 OR visits_1.scheduleId <= @toScheduleId) AND 
						(@fromPeriodId=-99 Or Perio.periodId>=@fromPeriodId) AND
						(@toPeriodId=-99 Or Perio.periodId<=@toPeriodId) AND
						(@startDate='09/09/1900' OR visitdetails_1.endTime>=@startDate) AND
						(@endDate='09/09/1900' OR visitdetails_1.endTime<=@endDate) 
						AND
						----------------Periods and dates
						 (@manufacturerId = '-99' OR
                         brands_1.manufacturerId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_2)) AND (@brandId = '-99' OR
                         brands_1.brandId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_1)) AND (@brandId = '-99' OR
                         brands_1.brandId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@brandId) AS rpt_FnSplit_3)) AND  (brandsSurveys_1.answer = @answer) 
AND        (@cityId = -99 OR
                         regions_1.cityId = @cityId) AND (@regionId = -99 OR
                         districts_1.regionId = @regionId) AND (@districtId = -99 OR
                         outlets_1.districtId = @districtId) AND  (@campaignId = -99 OR
                         campaignsbrands_1.campaignId = @campaignId)						 

						 --GROUP BY regions_1.cityId, cities_1.cityName, cities_1.cityNameEN, districts_1.regionId, regions_1.regionName, regions_1.regionNameEN, outlets_1.districtId, districts_1.districtName, districts_1.districtNameEN, 
       --                  visits_1.outletId, outlets_1.outletName, outlets_1.outletNameEN, prodQ.brandId, sc1.scheduleId, sc1.monthNo, monthes_1.monthName, monthes_1.monthNameEN, sc1.year, brands.brandNameEN, 
       --                  brands.brandName, questions.questionId, questions.questionText, questions.questionTextEN, brandsSurveys_1.answer, brandsSurveys_1.answerEN, brands.brandId, brands.manufacturerId, 
       --                  manufacturers.manufacturerName, manufacturers.manufacturerNameEN, brands.brandName, brands.brandNameEN, visitDetails_1.endTime, visits_1.visitId, campaignsbrands.campaignId, 
       --                  campaigns.campaignName, campaigns.campaignNameEN, brands.brandId, Perio.periodNameEN,Perio.periodId,outlets_1.chainId

END

GO

