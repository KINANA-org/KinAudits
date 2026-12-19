






CREATE PROCEDURE [dbo].[BE_Counters_ExecutionOutlets]
@executionId bigInt,
@start datetime,
@end datetime
AS
	SET NOCOUNT OFF;


SELECT   COUNT(DISTinCT V.outletId) 'First',0 'Second',0'Third'
FROM            executions as E
inner join campaigns as C
On E.campaignId=C.campaignId
Inner join campaignsVisits as CV 
On CV.campaignId= E.campaignId
inner join visits as V
On V.visitId=CV.visitId
Inner join visitDetails as VD
On VD.visitId = CV.visitId
WHERE executionId = @executionId
and VD.statusId=3
and VD.endTime between @start and @end

GO

