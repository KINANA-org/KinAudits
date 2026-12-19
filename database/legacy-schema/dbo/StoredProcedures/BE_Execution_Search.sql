






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Execution_Search]

@dealId bigInt,
@campaignId bigInt,
@date  date,
@statusId int

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT E.* , campaigns.campaignName,
P1.periodName 'FromPeriodName',p2.periodName 'ToPeriodName'
,CONCAT(ConCAT(M1.monthName,'-'),+S1.year) 'FromScheduleName' 
,CONCAT(ConCAT(M2.monthName,'-'),+S2.year) 'ToScheduleName'


 from executions as E
inner join campaigns on campaigns.campaignId = E.campaignId
left join periods as p1
on p1.periodId = E.fromPeriodId 
left join periods as p2
on p2.periodId = E.toPeriodId
left join schedules as S1
On S1.scheduleId  = E.fromScheduleId 
left join monthes as M1
On M1.monthNo = S1.monthNo
left join schedules as S2
on S2.scheduleId = E.toScheduleId
Left join monthes as M2
on M2.monthNo = S2.monthNo

	where
	( @dealId is null or  dealId = @dealId )
	AND (@campaignId is null or E.campaignId = @campaignId)
	AND (@statusId is Null or statusId = @statusId)
	
	and (
	(
	DATEPART(MONTH,@date) = DATEPART(MONTH,executionStartTime)
	 and DATEPART(YEAR,@date) = DATEPART(YEAR,executionStartTime)
	 )
	   OR 
	 (
	 DATEPART(MONTH,@date) = DATEPART(MONTH,executionEndTime)
	 and DATEPART(YEAR,@date) = DATEPART(YEAR,executionEndTime)
	 )
	 OR @date is null
	 )


	 Order by E.executionEndTime DESC
END

GO

