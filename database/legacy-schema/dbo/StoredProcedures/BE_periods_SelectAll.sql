






CREATE PROCEDURE [dbo].[BE_periods_SelectAll]
@campaignId bigInt
AS
	SET NOCOUNT ON;
SELECT        P.*,COUNT(ERP.reportInstanceId) 'ReportInstanceCount'
FROM            periods as P
LEFT JOIN executions as E
On E.fromPeriodId = P.periodId OR E.toPeriodId = P.periodId
LEFT JOIN executionReportsInstances as ERP
On ERP.executionId = E.executionId
WHERE P.campaignId = @campaignId
GROUP BY P.periodId,P.periodName,P.periodNameEN,P.campaignId,P.fromDate,P.toDate,P.isActive,P.isPublished,P.publishNotes,P.remarks

GO

