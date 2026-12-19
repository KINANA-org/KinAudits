






CREATE PROCEDURE [dbo].[BE_ExecutionReportInstances_Search]
@executionId bigInt,
@cityId bigInt,
@regionId bigInt,
@districtId bigInt,
@chainId bigInt,
@outletType bigInt,
@reportId bigInt,
@surveyId bigInt,
@categoyId bigInt,
@industryId bigInt,
@SegmentId bigInt,
@packUse BigInt,
@start datetime,
@end datetime

AS
	SET NOCOUNT ON;
	Select DISTINCT ERI.*,RS.reportSetNameEN,cities.cityNameEN,regions.regionNameEN,districts.districtNameEN from executionReportsInstances  as ERI
	inner join reportSets as RS
	On RS.reportSetId = ERI.reportSetId
	inner join surveysReports as SR
	On SR.surveyReportId = RS.surveyReportId
	inner join campaigns as C
	on C.campaignId = RS.campaignId
	Inner join campaignsVisits as CV
	On CV.campaignId = C.campaignId
	Inner join visits as V
	On V.visitId = CV.visitId
	Inner join visitDetails as VD
	On VD.visitId = V.visitId
	Inner join outlets as O
	On O.outletId = V.outletId
	left join cities 
	on cities.cityId = ERI.cityId 
	left join regions
	on regions.regionId = ERI.regionId
	left join districts 
	on districts.districtId = ERI.districtId
	LEFT join BE_ReportRunningParameters as ind
	ON ind.reportInstanceId= ERI.reportInstanceId and ind.parameterId = 24  -- Industry
	left join BE_ReportRunningParameters as seg
	On seg.reportInstanceId = ERI.reportInstanceId and seg.parameterId= 25 -- Segment
	LEFT join BE_ReportRunningParameters as cat
	ON cat.reportInstanceId= ERI.reportInstanceId and cat.parameterId = 22  -- Category
	left join BE_ReportRunningParameters as serve
	On serve.reportInstanceId = ERI.reportInstanceId and serve.parameterId= 51 -- PackUse

	WHERE executionId =@executionId
	and (ERI.cityId = @cityId OR @cityId is null  )
	and (ERI.regionId = @regionId OR @regionId is null)
	 and (((@chainId is NULL OR O.chainId = @chainId) OR (@chainId = -88 AND O.chainId IS NOT NULL) OR (@chainId = -77 AND O.chainId IS NULL)))
	 and (O.outletTypeId = @outletType OR @outletType is null)
	 and (ERI.districtId = @districtId OR @districtId is null)
	 and (RS.surveyId = @surveyId )
	 and SR.reportId = @reportId
	 and ERI.exportFormatId= 1
	 and (ind.parameterValue = @industryId OR @industryId is Null)
	 and (seg.parameterValue = @SegmentId OR @SegmentId is Null)
	 and (cat.parameterValue = @categoyId OR @categoyId is Null)
	 and (serve.parameterValue = @packUse OR @packUse is Null)
	 and VD.statusId=3
	and VD.endTime  >= @start
	and VD.endTime <= @end


	Order by ERI.reportSetId,ERI.cityId,ERI.regionId

GO

