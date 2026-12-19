






CREATE PROCEDURE [dbo].[BE_Execution_SelectbyUserId]
@userId nvarchar
AS
	SET NOCOUNT OFF;


SELECT executions.* ,C.dealId, C.campaignName,C.campaignNameEN,S.statusName from executions 
inner join campaigns as C on C.campaignId = executions.campaignId
inner join statuses as S
On S.statusId = executions.statusId
inner join deals as d
on d.dealId = C.dealId
inner join customers as cust
on cust.customerId= d.customerId
inner join customerUsers as CU
On CU.customerId = cust.customerId
WHERE CU.customerUserId = @userId

order by executionEndTime DESC

GO

