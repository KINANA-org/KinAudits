



CREATE PROCEDURE [dbo].[CWS_Manufacturer_NumVal_Pivot]
@campaignIds					Varchar(255),
@cityId					int
,@questionId				int,
@startDate				DateTime,
@endDate				DateTime,
@calculationMethod  int

AS
BEGIN
select questionText,LocationId,LocationName, manufacturerId,manufacturerName, TotalNumericAnswers,TotalNumericQuestions,OutletCount,ISNULL(IIF(@calculationMethod=1 ,IIF(TotalNumericQuestions>0, CAST((ROUND((Cast(TotalNumericAnswers as float)) / (Cast(TotalNumericQuestions as float)),2)*100) as varchar)+'%','0%'),CAST(TotalNumericAnswers as varchar)),'NA') as TotalValues
from(
	SELECT       distinct 
             questions.questionTextEN as questionText ,
			--IIF((@cityId=-99),cities.cityId,mainRegion.regionId) as LocationId,
			--IIF((@cityId=-99),cities.cityNameEn,mainRegion.regionNameEn) as LocationName, 
			IIF(@cityId=-111,'-111', IIF((@cityId=-99),cities.cityId,mainRegion.regionId)) as LocationId,
            IIF(@cityId=-111,'ALL', IIF((@cityId=-99),cities.cityNameEn,mainRegion.regionNameEn)) as LocationName,    
			  manQ.manufacturerId, 
			 ISNULL(NULLIF(mainManufactur.manufacturerNameEN,''),mainManufactur.manufacturerName) as manufacturerName, 
			(SELECT  COUNT(DISTINCT visits.outletId) AS Expr1
					FROM            outlets INNER JOIN
											 visits ON outlets.outletId = visits.outletId INNER JOIN
											 visitDetails outletsVD ON visits.visitId = outletsVD.visitId INNER JOIN
											 districts ON outlets.districtId = districts.districtId INNER JOIN
											 regions ON districts.regionId = regions.regionId INNER JOIN
											 cities ON regions.cityId = cities.cityId INNER JOIN
											 campaignsVisits on campaignsVisits.visitId=visits.visitId --and campaignsVisits.campaignId=mainCamp.campaignId
					WHERE        (outletsVD.statusId = 3)  
					            AND (@campaignIds=-99 OR (campaignsVisits.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds))))
							--	AND ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or regions.regionId = mainRegion.regionId)
							    AND (@cityId=-111 OR ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or regions.regionId = mainRegion.regionId))
								AND (@startDate='09/09/1900' Or outletsVD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR outletsVD.endTime<=@endDate)
								) OutletCount,

				(SELECT     Sum(CAST(manufacturersSurveys.answerEN AS int))
						FROM            manufacturersSurveys  INNER JOIN
										manufacturersQuestions  ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
										inner join visits on visits.visitId=manufacturersSurveys.visitId
										inner join visitDetails subVD on subVD.visitId=visits.visitId
										inner join outlets  on outlets.outletId=visits.outletId
										inner join districts  on districts.districtId=outlets.districtId
										INNER JOIN regions shelfRegion  ON districts.regionId = shelfRegion.regionId 
										INNER JOIN cities ON shelfRegion.cityId = cities.cityId 
										INNER JOIN  campaignsVisits on campaignsVisits.visitId=visits.visitId --and campaignsVisits.campaignId=mainCamp.campaignId
				
						WHERE        (manufacturersQuestions.questionId =manQ.questionId )
									 AND (@campaignIds=-99 OR (campaignsVisits.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds))))
									 --AND ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or shelfRegion.regionId = mainRegion.regionId)
									 AND (@cityId=-111 OR ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or shelfRegion.regionId = mainRegion.regionId))
									 AND (@startDate='09/09/1900' Or subVD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR subVD.endTime<=@endDate)
									  ) as TotalNumericQuestions
						,
						(SELECT     Sum(CAST(manufacturersSurveys.answerEN AS int))
						FROM            manufacturersSurveys  INNER JOIN
										manufacturersQuestions  ON manufacturersSurveys.surveyQuestionId = manufacturersQuestions.surveyQuestionId
										inner join visits on visits.visitId=manufacturersSurveys.visitId
										inner join visitDetails subVD on subVD.visitId=visits.visitId
										inner join outlets  on outlets.outletId=visits.outletId
										inner join districts  on districts.districtId=outlets.districtId
										INNER JOIN regions shelfRegion  ON districts.regionId = shelfRegion.regionId 
										INNER JOIN cities ON shelfRegion.cityId = cities.cityId 
										INNER JOIN  campaignsVisits on campaignsVisits.visitId=visits.visitId --and campaignsVisits.campaignId=mainCamp.campaignId
				
						WHERE        (manufacturersQuestions.questionId =manQ.questionId )
									AND (@campaignIds=-99 OR (campaignsVisits.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds))))
							
									 AND (manufacturersQuestions.manufacturerId  = mainManufactur.manufacturerId) 
									 AND (@cityId=-111 OR ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or shelfRegion.regionId = mainRegion.regionId))
									 AND (@startDate='09/09/1900' Or subVD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR subVD.endTime<=@endDate)
									  ) as TotalNumericAnswers

FROM       cities
						INNER JOIN   regions mainRegion  ON mainRegion.cityId = cities.cityId 
						 INNER JOIN   districts ON districts.regionId = mainRegion.regionId 
						 INNER JOIN   outlets as outlets_1 ON outlets_1.districtId = districts.districtId
						 INNER JOIN   visits VS ON VS.outletId = outlets_1.outletId 
						 INNER JOIN   visitDetails ON VS.visitId = visitDetails.visitId
						 INNER JOIN   campaignsVisits ON campaignsVisits.visitId=VS.visitId 
						 INNER JOIN   campaigns mainCamp On mainCamp.campaignId=campaignsVisits.campaignId 
						 INNER JOIN   campaignsManufacturers On campaignsManufacturers.campaignId=mainCamp.campaignId 
						 INNER JOIN   campaignsManufacturersQuestions ON campaignsManufacturersQuestions.campaignManufacturerId=campaignsManufacturers.campaignManufacturerId 
						 INNER JOIN	  manufacturers mainManufactur ON campaignsManufacturers.manufacturerId = mainManufactur.manufacturerId 
						 INNER JOIN   manufacturersQuestions manQ  ON mainManufactur.manufacturerId = manQ.manufacturerId 
						 INNER JOIN   questions ON manQ.questionId = questions.questionId 
						
						 Left Join manufacturersSurveys on manufacturersSurveys.visitId=vs.visitId
						 
WHERE        
	(@campaignIds='-99' OR mainCamp.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds)))
AND (visitDetails.statusId = 3)  
 AND       (@cityId = -111 OR (@cityId = -99 OR   mainRegion.cityId = @cityId))                       
---AND        (@manufacturerID = '-99' OR manQ.manufacturerId IN (SELECT Value FROM rpt_FnSplit(@manufacturerID)))
AND 
(questions.questionId=@QuestionId)
AND (@startDate='09/09/1900' OR visitDetails.endTime>=@startDate) 
AND (@endDate='09/09/1900' OR visitDetails.endTime<=@endDate)	 
-------------------------------------------------------
) as derivedTable
where OutletCount>0 --and TotalNumericQuestions>0
order by LocationId,manufacturerId
END

GO

