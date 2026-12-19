






CREATE PROCEDURE [dbo].[BE_ExecutionReportInstances_getHeaderData]
@reportInstanceId bigInt

AS
	SET NOCOUNT ON;
	SELECT P.parameterValue 'ReportName' 
, 
	(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 55 ) as 'Segment'

	,(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 38 ) as'ProductName'

	,(SELECT P.parameterValue from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 42 ) as 'ServeType' 

	,(SELECT P.parameterValue from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 45 ) as 'BrandName' 
	,
	(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 47 ) as 'FromSchedule'

	,(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 48 ) as 'ToSchedule'

	,(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 57 ) as 'manufacturerName'

	,(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 61 ) as 'OutletTypename'

	,(SELECT P.parameterValue  from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 62 ) as 'chainName'
	
	from executionReportsParameters as P
	WHERE P.reportInstanceId= @reportInstanceId
	and P.parameterId= 37

GO

