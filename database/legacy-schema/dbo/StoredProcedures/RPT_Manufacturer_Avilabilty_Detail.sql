



Create PROCEDURE [dbo].[RPT_Manufacturer_Avilabilty_Detail]
@campaignId					int,
@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@manufacturerId		varchar(MAX),
@fromScheduleId		int,
@toScheduleId		int,
@questionId			Varchar(255),
@answer                   nvarchar(Max),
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
select distinct VS.visitId , VD.endTime, VD.statusId, outlets.outletId,
ISNULL(NULLIF(CAST(outlets.outletNameEn as nvarchar),''), outlets.outletName) as outletName, outlets.districtId,
ISNULL(NULLIF(CAST(districts.districtNameEN as nvarchar), ''), districts.districtName)   as districtName,   
ISNULL(NULLIF(Cast(regions.regionNameEn as nvarchar), ''), regions.regionName)  AS regionName, regions.cityId, 
ISNULL(NULLIF(Cast(cities.cityNameEn as nvarchar),''),cities.cityName) AS cityName, SC1.scheduleId, SC1.monthNo, SC1.year,
ISNULL(NULLIF(Cast(monthes.monthNameEn as nvarchar),''),monthes.monthName) as monthName, 
Man.manufacturerId,
ISNULL(NULLIF(Cast(Man.manufacturerNameEn as nvarchar),''),Man.manufacturerName) AS manufacturerName,
isNull((SELECT        manufacturersSurveys.answer 
FROM            manufacturersSurveys  INNER JOIN
                                                         manufacturersQuestions  ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
 WHERE        (manufacturersQuestions.questionId = @questionId1) AND 
              (manufacturersQuestions.manufacturerId  = Man.manufacturerId) and (manufacturersSurveys.visitId=VD.visitId) ),N'لا') as warmShelf
,

isNull((SELECT        manufacturersSurveys.answer 
FROM            manufacturersSurveys  INNER JOIN
                                                         manufacturersQuestions  ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
 WHERE        (manufacturersQuestions.questionId = @questionId2) AND 
              (manufacturersQuestions.manufacturerId  = Man.manufacturerId) and (manufacturersSurveys.visitId=VD.visitId) ),N'لا')as coldShelf,

					(SELECT  COUNT(DISTINCT visits.visitId) AS Expr1
					FROM            outlets INNER JOIN
											 visits ON outlets.outletId = visits.outletId INNER JOIN
											 visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
											 districts ON outlets.districtId = districts.districtId INNER JOIN
											 regions ON districts.regionId = regions.regionId INNER JOIN
											 cities ON regions.cityId = cities.cityId INNER JOIN
											 manufacturersSurveys ON visits.visitId = manufacturersSurveys .visitId INNER JOIN
											 manufacturersQuestions ON manufacturersSurveys .surveyQuestionId = manufacturersQuestions .surveyQuestionId  

					WHERE        (visitDetails.statusId = 3)
								AND (@districtId=-99 OR districts.districtId = @districtId) 
								AND (@regionId=-99 or regions.regionId = @regionId) 
								AND (@cityId=-99 Or cities.cityId = @cityId)
								And manufacturersQuestions.manufacturerId=Man.manufacturerId
								and manufacturersQuestions.questionId in(@questionId1,@questionId2) AND
								((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL))
								AND
								(@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) AND (@toScheduleId=-99 OR SC1.scheduleId <= @toScheduleId) AND 
(@fromPeriodId=-99 OR perio.periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' Or VD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR VD.endTime<=@endDate)

					) OutletCount,perio.periodId,perio.periodNameEN


FROM
                manufacturersSurveys INNER JOIN
						 campaignsManufacturersQuestions ON manufacturersSurveys.surveyQuestionId=campaignsManufacturersQuestions.surveyQuestionId Inner Join
                         manufacturersQuestions manQ ON manufacturersSurveys.surveyQuestionId = manQ.surveyQuestionId INNER JOIN
                         manufacturers Man ON manQ.manufacturerId = Man.manufacturerId INNER JOIN
                         campaignsManufacturers On campaignsManufacturersQuestions.surveyQuestionId=manQ.surveyQuestionId  Inner Join
						 visits VS ON manufacturersSurveys.visitId = VS.visitId INNER JOIN
                         visitDetails vd ON VS.visitId = vd.visitId INNER JOIN
                         questions ON manQ.questionId = questions.questionId INNER JOIN
                         outlets ON VS.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules SC1 ON VS.scheduleId = SC1.scheduleId Inner Join
						 monthes On SC1.monthNo=monthes.monthNo Inner Join
						 campaigns On campaigns.campaignId=campaignsManufacturers.campaignId
						 LEFT OUTER JOIN periods perio ON perio.campaignId = campaigns.campaignId AND perio.fromDate <= vd.endTime AND perio.toDate >= vd.endTime
 
WHERE        (vd.statusId = 3) AND 
(@OutletID = - 99 OR outlets.outletId = @OutletID) AND 
((@chainId = -99 OR outlets.chainId = @chainId) OR (@chainId = -88 AND outlets.chainId IS NOT NULL) OR (@chainId = -77 AND outlets.chainId IS NULL)) AND
(@outletTypeId = - 99 OR outlets.outletTypeId = @outletTypeId) AND 
(@districtId = - 99 OR outlets.districtId = @districtId) AND 
(@regionId = - 99 OR regions.regionId = @regionId) AND 
(@cityId = - 99 OR regions.cityId = @cityId) AND 
(@manufacturerId = '-99' OR Man.manufacturerId IN (SELECT Value FROM dbo.rpt_FnSplit(@manufacturerId) AS rpt_FnSplit_1)) AND
(@campaignId=-99 OR campaigns.campaignId=@campaignId) AND
(@fromScheduleId=-99 OR SC1.scheduleId >= @fromScheduleId) AND (@toScheduleId=-99 OR SC1.scheduleId <= @toScheduleId) AND 
(@fromPeriodId=-99 OR perio.periodId>=@fromPeriodId) AND (@toPeriodId=-99 OR perio.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' Or VD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR VD.endTime<=@endDate)
) as derivedTable
where 
(derivedTable.warmShelf = @Answer OR derivedTable.coldShelf=@Answer ) AND
((@Answer = N'نعم') OR (derivedTable.warmShelf = derivedTable.coldShelf)) 
END

GO

