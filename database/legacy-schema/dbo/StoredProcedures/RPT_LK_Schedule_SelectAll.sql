


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Schedule_SelectAll]
@campaignId		int
AS
BEGIN

SELECT    Distinct    schedules.scheduleId, monthes.monthName + ' ' + CAST(schedules.year AS nvarchar) AS Expr1, monthes.monthNameEN + ' ' + CAST(schedules.year AS nvarchar) AS Expr2
FROM            campaignsVisits INNER JOIN
                         campaigns ON campaignsVisits.campaignId = campaigns.campaignId INNER JOIN
                         visits ON campaignsVisits.visitId = visits.visitId INNER JOIN
                         schedules INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo ON visits.scheduleId = schedules.scheduleId
WHERE        (schedules.isActive = 1) and campaigns.campaignId=@campaignId

END

GO

