




CREATE PROCEDURE [dbo].[RPT_Brands_MultipleChoice_Detail]
@campaignId				int,
@cityId					int,
@regionId				int,
@districtId				int,
@outletTypeId			int,
@chainId				int,
@outletId				int,
@manufacturerId         varchar(255),
@brandId				varchar(255),
@questionId				varchar(MAX),
@fromScheduleId         int,
@toScheduleId			int,
@fromPeriodId			int,
@toPeriodId				int,
@startDate				Datetime,
@endDate				Datetime
,@answer					nvarchar(255)

AS
BEGIN

SELECT       ISNULL(NULLIF(Cast(cities.cityNameEn as nvarchar),''),cities.cityName) as cityName,
			ISNULL(NULLIF(Cast(regions.regionNameEn as nvarchar),''),regions.regionName) as regionName,
			ISNULL(NULLIF(Cast(districts.districtNameEn as nvarchar),''),districts.districtName) as districtName,
			ISNULL(NullIF(Cast(outlets.outletNameEN as nvarchar),''),outlets.outletName) as outletName,
			questions.questionTextEN,
			brandsQuestions.brandId, 
			ISNULL(NULLIF(Cast(brands.brandNameEN as nvarchar(MAX)),''),brands.brandName) as brandName, 
			ISNULL(NULLIF(Cast(manufacturers.manufacturerNameEN as nvarchar),''),manufacturers.manufacturerName) as manufacturerName, 
			COUNT(Distinct brandsSurveys.answer) AS Expr1, 
			SC1.scheduleId, visitDetails.endTime,
            ISNULL(NULLIF(Cast(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName, 
			SC1.year,brandsSurveys.answerEN as answer,
									  (
						 SELECT        COUNT(outlets.outletId) AS Expr1
FROM            outlets INNER JOIN
                         visits ON outlets.outletId = visits.outletId INNER JOIN
						 visitDetails On visitDetails.visitId=visits.visitId Inner join
                         districts ON outlets.districtId = districts.districtId INNER JOIN
						 campaignsVisits On campaignsVisits.visitId=visits.visitId Inner Join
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
						 and (@cityId= -99 or cities.cityId=@cityId)
						 and (visitDetails.statusId=3) AND (@campaignId=-99 OR campaignsVisits.campaignId=@campaignId)  AND
						 (@fromScheduleId=-99 OR (visits.scheduleId = sc1.scheduleId)) AND
						(@fromPeriodId=-99 OR (periods.periodId=Perio.periodId)) AND
						(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
						(@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
						 (visitDetails.statusId=3) AND  (@campaignId=-99 OR campaignsVisits.campaignId=@campaignId) 
						 ) as OutletCount,Perio.periodId,Perio.periodNameEn
FROM            brandsSurveys INNER JOIN
						 campaignsbrandsQuestions ON brandsSurveys.surveyQuestionId=campaignsbrandsQuestions.surveyQuestionId Inner Join
                         brandsQuestions ON brandsSurveys.surveyQuestionId = brandsQuestions.surveyQuestionId INNER JOIN
                         brands ON brandsQuestions.brandId = brands.brandId INNER JOIN
						 manufacturers On brands.manufacturerId= manufacturers.manufacturerId Inner Join
						 campaignsbrands On brands.brandId=campaignsbrands.brandId  Inner Join
                         questions ON brandsQuestions.questionId = questions.questionId INNER JOIN
                         visits ON brandsSurveys.visitId = visits.visitId INNER JOIN
						 visitDetails ON visitDetails.visitId=visits.visitId Inner Join
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         schedules SC1 ON visits.scheduleId = SC1.scheduleId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         monthes ON SC1.monthNo = monthes.monthNo Inner Join
						 campaigns On campaigns.campaignId=campaignsbrands.campaignId 
						 LEFT OUTER JOIN periods Perio ON Perio.campaignId = campaigns.campaignId AND Perio.fromDate <= visitDetails.endTime AND Perio.toDate >= visitDetails.endTime
WHERE					(@campaignId=-99 OR campaignsbrands.campaignId=@campaignId) AND
						(questions.questionTypeId = 1) AND (@OutletID = -99 OR
                         outlets.outletId = @OutletID) AND 
						 ((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) 
						 AND (@outletTypeId = -99 OR  outlets.outletTypeId = @outletTypeId) 
						 AND (@districtId = -99 OR  outlets.districtId = @districtId) 
						 AND (@regionId = -99 OR regions.regionId = @regionId) 
						 AND (@cityId = -99 OR regions.cityId = @cityId) 
						 AND (@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) AND 
						 (@toScheduleId=-99 OR SC1.scheduleId <= @toScheduleId) AND 
						 (@fromPeriodId=-99 Or Perio.periodId>=@fromPeriodId) AND
						 (@toPeriodId=-99 OR Perio.periodId<=@toPeriodId) AND
						 (@startDate='09/09/1900' OR VisitDetails.endTime>=@startDate) AND
						 (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate) AND
                         (@Answer='-99' OR brandsSurveys.answer = @Answer) AND (questions.questionId = @QuestionId) AND
						 (@brandID = '-99' OR brandsQuestions.brandId IN (SELECT Value FROM rpt_FnSplit(@brandID)))
GROUP BY brandsQuestions.brandId, brands.brandName,brands.brandNameEN, SC1.scheduleId, monthes.monthName,monthes.monthNameEN, SC1.year,brandsSurveys.answer ,Perio.periodId,Perio.periodNameEn,
cities.cityNameEn,cities.cityName,regions.regionNameEn,regions.regionName,districts.districtNameEn,districts.districtName,
outlets.outletNameEN,outlets.outletName,questions.questionTextEN,visitDetails.endTime,manufacturers.manufacturerNameEN,manufacturers.manufacturerName,brandsSurveys.answerEN
        
						 
						 
						 
						 END

GO

