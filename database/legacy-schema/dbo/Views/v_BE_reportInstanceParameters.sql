













CREATE View [dbo].[v_BE_reportInstanceParameters]

as


SELECT 
	   ERI.reportInstanceId,
	   C.cityId,C.cityNameEn, -- city
	   R.regionId,R.regionNameEN, -- Region
	   D.districtId,D.districtNameEN, -- District
	   OT.outletTypeId, OT.outletTypeNameEN, -- Outlet Type
	   O.outletId, O.outletNameEN,   -- Outlet
	   RS.chainId, ch.chainNameEN , -- Chain
	   Cat.categoryId, cat.categoryNameEN, -- Category
	   RS.presentationFormId,    -- presentationForm
	   RS.calculationMethodId,    -- CalculationMethod
	   Cla.classificationId, Cla.classificationNameEN, -- Classification
	   E.fromPeriodId, fr_Per.periodNameEn 'FromPeriodName',  -- From Period
	   E.toPeriodId, To_Per.periodNameEn 'ToPeriodName',  -- To Period
	   E.fromDate ,E.toDate, -- Date
	   E.fromScheduleId, CONCAT(CONCAT(m1.monthNameEN,' '),Fr_Sch.year) 'fromScheduleName', --FROM Schedule
	   E.toScheduleId, CONCAT(CONCAT(m2.monthNameEN,' '),To_Sch.year) 'ToScheduleName', --To Schedule
	   E.campaignId,    -- CampaignId
	   RS.industryId,   -- Industry
	   RS.segmentId,Seg.segmentNameEN,    -- Segment
	    Prod.productId,Prod.productNameEN, -- Product
		RS.packUseId, PU.packUseNameEN ,  --Pack Use
		PTypes.packTypeId, PTypes.packTypeNameEN, -- PackType
	    PSU.sizeUnitId , PSU.sizeUnitNameEN,  -- Pack Size
		pack.packId,  -- PackId
		Q.questionId , RPT.reportNameEN 'questionTextEN', -- Question
		RS.surveyId ,
	    RT.reportTemplateKey,    -- Report Template
		RS.answer, -- Answer,
		
		RS.groupedBy,
		RS.headerGroupedBy,
		E.intervalTypeId

	    from executionReportsInstances as ERI
Inner JOIN executions as E
On ERI.executionId = E.executionId
Inner JOIN reportSets as RS
On RS.reportSetId = ERI.reportSetId
LEFT JOIN cities as C 
On C.cityId = ERI.cityId
LEFT JOIN districts as D
On D.districtId = ERI.districtId
LEFT JOIN regions as R
On R.regionId = ERI.regionId
LEFT JOIN outletTypes as OT
On OT.outletTypeId = RS.outletTypeId
LEFT JOIN outlets as O
On O.outletId = RS.outletId
Inner JOIN surveysReports as suvRep
On suvRep.surveyReportId = RS.surveyReportId
Inner JOIN reportsQuestions as RQ
On RQ.reportId = suvRep.reportId
Inner JOIN questions as Q
On Q.questionId = RQ.questionId
Inner JOIN presentationForms as PF
On PF.presentationFormId = RS.presentationFormId
LEFT JOIN schedules as Fr_Sch
On Fr_Sch.scheduleId = E.fromScheduleId
LEFT JOIN schedules as To_Sch
On To_Sch.scheduleId = E.toScheduleId
LEFT JOIN periods as fr_Per
On fr_Per.periodId = E.fromPeriodId 
LEFT JOIN periods as To_Per
On To_Per.periodId = E.toPeriodId
LEFT JOIN chains as Ch
On ch.chainId = RS.chainId
LEFT JOIN classifications as Cla
On CLa.classificationId = RS.classificationId
LEFT JOIn categories as Cat
On cat.categoryId = RS.categoryId
LEFT join campaignsProductsQuestions as CPQ
On CPQ.reportSetId = RS.reportSetId
LEFT join campaignsProducts as CP
On CP.campaignProductId =CPQ.campaignProductId
LEFT JOIN products as Prod
On Prod.productId = CP.productId 
LEFT JOIN packs as pack
On pack.packId = Prod.packId
LEFT JOIN packUses as PU
On PU.packUseId = pack.packUseId
LEFT JOIN packTypes as PTypes
On PTypes.packTypeId = pack.packTypeId
LEFT JOIN packSizeUnits as PSU
ON PSU.sizeUnitId = pack.sizeUnitId
LEFT JOIN segments as Seg
On Seg.segmentId = RS.segmentId

Inner JOIN surveysReports as SuvRpt



On SuvRpt.surveyReportId = RS.surveyReportId
Inner JOIN reports as Rpt
	On Rpt.reportId = SuvRpt.reportId 
	Inner JOIN reportTemplates as RT
	On Rpt.reportTypeId = RT.reportTypeId and RS.surveyId = RT.surveyId
	Inner JOIN reportTemplatesPresentations as RTP
	On RTP.presentationFormId = RS.presentationFormId 
	and RTP.reportTemplateId= RT.reportTemplateId

left join monthes as m1 
on m1.monthNo = Fr_Sch.monthNo
left join monthes as m2
on m2.monthNo = To_Sch.monthNo

GO

