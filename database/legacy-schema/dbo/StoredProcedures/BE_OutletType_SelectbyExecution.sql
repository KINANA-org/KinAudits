






Create PROCEDURE [dbo].[BE_OutletType_SelectbyExecution]
@executionId bigInt,
@start datetime,
@end dateTime
AS
	SET NOCOUNT ON;
SELECT    DISTINCT   OT.*
FROM            outletTypes as OT
Inner join outlets as O
On O.outletTypeId = OT.outletTypeId
Inner join visits as V
On V.outletId = O.outletId
Inner join campaignsVisits as CV
On CV.visitId = V.visitId
Inner join campaigns as Cmp
on Cmp.campaignId = CV.campaignId
Inner join executions as E
On E.campaignId = cmp.campaignId
inner join visitDetails as VD
On VD.visitId = V.visitId
WHERE E.executionId= @executionId
and VD.statusId=3
and VD.endTime  >= @start
and VD.endTime <= @end

GO

