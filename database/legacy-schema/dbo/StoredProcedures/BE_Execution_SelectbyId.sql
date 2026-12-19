






CREATE PROCEDURE [dbo].[BE_Execution_SelectbyId]
@executionId bigInt
AS
	SET NOCOUNT OFF;


SELECT executions.* , campaigns.campaignName,campaigns.campaignNameEN,S.statusName from executions 
inner join campaigns on campaigns.campaignId = executions.campaignId
inner join statuses as S
On S.statusId = executions.statusId
WHERE executionId = @executionId

GO

