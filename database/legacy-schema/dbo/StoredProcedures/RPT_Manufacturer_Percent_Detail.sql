




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Manufacturer_Percent_Detail]
@campaignId					int,
@manufacturerId			    varchar(Max)
,@outletId					int
,@chainId					int
,@outletTypeId				int
,@districtId				int
,@regionId					int
,@cityId					int
,@fromScheduleId			int
,@toScheduleId				int
,@answer					nvarchar(50)
,@questionId				Varchar(255),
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


SELECT        DISTINCT
schedules.scheduleId,ISNULL(NULLIF(CAST(monthes.monthNameEN as nvarchar),''),monthes.monthName) as monthName,schedules.year,
questions.questionTextEN questionName1,
ISNULL(NULLIF(CAST(Man.manufacturerNameEN as nvarchar),''),Man.manufacturerName) as manufacturerName,Man.manufacturerId,
			  ISNULL(NULLIF(Cast(districts.districtName as nvarchar),''),districts.districtName) as districtName ,
              ISNULL(NULLIF(Cast(regions.regionNameEN as nvarchar),''),regions.regionName) as regionName,
			  ISNULL(NULLIF(Cast(cities.cityNameEN as nvarchar),''),cities.cityName) as cityName,
			  ISNULL(NULLIF(CAST(OU.outletNameEN as nvarchar),''),OU.outletName) as outletName,
			  visitDetails.endTime,
Cast(manufacturersSurveys.answer as float) as questionAnswer1,
(Select questions.questionTextEN from questions Where questionId=@questionId2) as questionName2,
(
SELECT SUM(CAST(manufacturersSurveys.answer as float))
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
Where
(manufacturersQuestions.manufacturerId=Man.manufacturerId) AND
(manufacturersSurveys.visitId=VS.visitId) AND
(manufacturersQuestions.questionId=@questionId2) AND
(manufacturersSurveys.answer IS NOT NULL)
) as questionAnswer2,
periods.periodId,periods.periodNameEN
FROM            manufacturersSurveys INNER JOIN
                         manufacturersQuestions on manufacturersQuestions.surveyQuestionId=manufacturersSurveys.surveyQuestionId  Inner join
						campaignsManufacturersQuestions ON manufacturersQuestions.surveyQuestionId = campaignsManufacturersQuestions.surveyQuestionId INNER JOIN
						 manufacturers Man ON manufacturersQuestions.manufacturerId = Man.manufacturerId INNER Join
						 campaignsManufacturers On Man.manufacturerId=campaignsManufacturers.manufacturerId  Inner Join
                         visits VS ON manufacturersSurveys.visitId = VS.visitId INNER JOIN
                         visitDetails ON VS.visitId = visitDetails.visitId INNER JOIN
                         questions ON manufacturersQuestions.questionId = questions.questionId INNER JOIN
                         outlets OU ON VS.outletId = OU.outletId INNER JOIN
                         districts ON OU.districtId = districts.districtId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         schedules ON VS.scheduleId = schedules.scheduleId Inner Join
						 monthes On schedules.monthNo=monthes.monthNo  Inner join
						 campaigns On campaignsManufacturers.campaignId=campaigns.campaignId
						 LEFT OUTER JOIN periods ON periods.campaignId = campaigns.campaignId AND periods.fromDate <= visitDetails.endTime AND periods.toDate >= visitDetails.endTime
--
WHERE
(@campaignId=-99 OR campaignsManufacturers.campaignId=@campaignId) AND
(visitDetails.statusId = 3)
AND (@OutletID = -99 OR OU.outletId = @OutletID) AND
((@chainId = -99 OR OU.chainId = @chainId) OR (@chainId = -88 AND OU.chainId IS NOT NULL) OR (@chainId = -77 AND OU.chainId IS NULL)) 
AND (@outletTypeId = -99 OR OU.outletTypeId = @outletTypeId) 
AND (@districtId = -99 OR OU.districtId = @districtId) 
AND (@regionId = -99 OR regions.regionId = @regionId) 
AND (@cityId = -99 OR regions.cityId = @cityId) 
AND        (@manufacturerID = '-99' OR Man.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
AND (questions.questionId=@questionId1 ) 
-------------------------------------------------------Periods 14-04-2017
AND (@fromScheduleId=-99 OR schedules.scheduleId >= @fromScheduleId) 
AND (@toScheduleId=-99   OR schedules.scheduleId <= @toScheduleId) 
AND
(@fromPeriodId=-99 OR periods.periodId>=@fromPeriodId) AND
(@toPeriodId=-99 OR periods.periodId<=@toPeriodId) AND
(@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) AND
(@endDate='09-09/1900' OR visitDetails.endTime<=@endDate)	 
-------------------------------------------------------Periods 14-04-2017
--GROUP BY 
--manufacturersSurveys.answer, 
--CONVERT(int, manufacturersSurveys.answer), 
--monthes.monthName,monthes.monthNameEN,
--schedules.year, 
--Man.manufacturerName,
--Man.manufacturerNameEN,
--manufacturersQuestions.questionId,
--visitDetails.statusId,
--OU.outletName,
--OU.outletNameEN, 
--visitDetails.endTime,
--OU.outletId ,
--districts.districtName,
--districts.districtNameEN,
--regions.regionName,
--regions.regionNameEN,
--cities.cityName,
--cities.cityNameEN,
--VS.scheduleId,
--questions.questionTextEN,
--Man.manufacturerId,
--VS.visitId,
--schedules.scheduleId
--,periods.periodId,periods.periodNameEN
END

GO

