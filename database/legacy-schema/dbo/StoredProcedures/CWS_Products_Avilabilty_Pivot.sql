









CREATE PROCEDURE [dbo].[CWS_Products_Avilabilty_Pivot]
@campaignIds					Varchar(255),
@cityId					int,
@categoryId			int,
@packUseId		int,
@questionIds			Varchar(255),
@startDate				DateTime,
@endDate				DateTime

AS
BEGIN

select LocationId,LocationName, productId,packSize +'-'+packTypeName +'-'+ manufacturerName+'-'+brandName as'productName',manufacturerName,brandName,packSize,packTypeName,TotalShelfs,OutletCount,
CAST((ROUND((Cast(TotalShelfs as float)) / (Cast(OutletCount as float)),2)*100) as varchar)+' % ' AvilabilityPercentage ,packId,size,packTypeId
from(
select distinct 
IIF(@cityId=-111,'-111', IIF((@cityId=-99),cities.cityId,mainRegion.regionId)) as LocationId,
IIF(@cityId=-111,'ALL', IIF((@cityId=-99),cities.cityNameEn,mainRegion.regionNameEn)) as LocationName,   
Pr1.productId,
CAST(packs.packSize as nvarchar)+' '+packSizeUnits.sizeUnitLettersEN as packSize,
packTypes.packTypeNameEN as packTypeName,
ISNULL(NULLIF (Pr1.productNameEn,''),Pr1.productName) As productName, 
ISNULL(NULLIF( manufacturers.manufacturerNameEn,''),manufacturers.manufacturerName) AS manufacturerName ,
brands.brandNameEN AS brandName,packs.packId,packs.roundedSize as size,packs.packTypeId as packTypeId,

                    
(   SELECT     count(DISTINCT visits.outletId)
FROM            productsSurveys  INNER JOIN
                productsQuestions  ON productsSurveys.surveyQuestionId = productsQuestions.surveyQuestionId
				inner join visits on visits.visitId=productsSurveys.visitId
				inner join visitDetails subVD on subVD.visitId=visits.visitId
				inner join outlets  on outlets.outletId=visits.outletId
				inner join districts  on districts.districtId=outlets.districtId
				INNER JOIN regions shelfRegion  ON districts.regionId = shelfRegion.regionId 
                INNER JOIN cities ON shelfRegion.cityId = cities.cityId 
				INNER JOIN  campaignsVisits on campaignsVisits.visitId=visits.visitId --and campaignsVisits.campaignId=mainCamp.campaignId
				
WHERE        (productsQuestions.questionId IN (SELECT Value FROM dbo.rpt_FnSplit(@questionIds)) And productsSurveys.answerEN='Yes')  
             AND (productsQuestions.productId  = Pr1.productId) 
			 AND (@cityId=-111 OR ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or shelfRegion.regionId = mainRegion.regionId))
			 AND (@startDate='09/09/1900' Or subVD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR subVD.endTime<=@endDate)
			 AND	(@campaignIds='-99' OR campaignsVisits.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds)))
			  ) as TotalShelfs,


					(SELECT  COUNT(DISTINCT visits.outletId) AS Expr1
					FROM            outlets INNER JOIN
											 visits ON outlets.outletId = visits.outletId INNER JOIN
											 visitDetails outletsVD ON visits.visitId = outletsVD.visitId INNER JOIN
											 districts ON outlets.districtId = districts.districtId INNER JOIN
											 regions ON districts.regionId = regions.regionId INNER JOIN
											 cities ON regions.cityId = cities.cityId  
											 INNER JOIN  campaignsVisits on campaignsVisits.visitId=visits.visitId --and campaignsVisits.campaignId=mainCamp.campaignId
					WHERE        (outletsVD.statusId = 3)  
								AND (@cityId=-111 OR ((@cityId=-99 and cities.cityId=mainRegion.cityId ) or regions.regionId = mainRegion.regionId))
								AND (@startDate='09/09/1900' Or outletsVD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR outletsVD.endTime<=@endDate)
								AND	(@campaignIds='-99' OR campaignsVisits.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds)))
			 								) OutletCount


FROM            
			 cities
						 INNER JOIN   regions mainRegion  ON mainRegion.cityId = cities.cityId 
						 INNER JOIN   districts ON districts.regionId = mainRegion.regionId 
						 INNER JOIN   outlets as outlets_1 ON outlets_1.districtId = districts.districtId
						 INNER JOIN   visits VS ON VS.outletId = outlets_1.outletId 
						 INNER JOIN   visitDetails vd ON VS.visitId = vd.visitId
						 INNER JOIN   campaignsVisits ON campaignsVisits.visitId=VS.visitId 
						 INNER JOIN   campaigns mainCamp On mainCamp.campaignId=campaignsVisits.campaignId 
						 INNER JOIN   campaignsProducts On campaignsProducts.campaignId=mainCamp.campaignId 
						 INNER JOIN   campaignsProductsQuestions ON campaignsProductsQuestions.campaignProductId=campaignsProducts.campaignProductId 
						 INNER JOIN	  Products as Pr1 ON campaignsProducts.productId = Pr1.productId 
						 INNER JOIN   ProductsQuestions prodQ  ON Pr1.productId = prodQ.productId 
						 INNER JOIN   questions ON prodQ.questionId = questions.questionId
						 Inner Join brands On Pr1.brandId=brands.brandId
						 Inner Join categories On Pr1.categoryId=categories.categoryId
						 Inner Join packs On Pr1.packId=packs.packId 
						 Inner Join packSizeUnits On packs.sizeUnitId =packSizeUnits.sizeUnitId
						 Inner Join packUses On packs.packUseId =packUses.packUseId
						 Inner Join packTypes On packs.packTypeId=packTypes.packTypeId
                         Inner Join manufacturers On brands.manufacturerId=manufacturers.manufacturerId

						 Left Join productsSurveys as productsSurveys1 on productsSurveys1.visitId=vs.visitId

						
 
WHERE        (vd.statusId = 3)  
	AND	(@cityId=-111 OR (@cityId = - 99 OR mainRegion.cityId = @cityId))
	AND (@categoryId=-99 Or categories.categoryId=@categoryId) 
	AND (@packUseId=-99 Or packUses.packUseId=@packUseId) 
	AND	(@campaignIds='-99' OR mainCamp.campaignId IN (SELECT Value FROM dbo.rpt_FnSplit(@campaignIds)))
	AND (VD.statusId = 3)  
	AND (@startDate='09/09/1900' Or VD.endTime>=@startDate ) AND (@endDate='09/09/1900' OR VD.endTime<=@endDate)
	-- Adding this line 
	AND prodQ.questionId IN (SELECT Value FROM dbo.rpt_FnSplit(@questionIds))
) as derivedTable
where OutletCount>0
--order by LocationId,productId


order by LocationId,size,packTypeId 
END

GO

