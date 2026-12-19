


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[rpt_GetScheduleName]
	-- Add the parameters for the stored procedure here
@scheduleID		int
AS
BEGIN

SELECT        monthes.monthNameEN, schedules.year, schedules.scheduleId
FROM            schedules INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
WHERE        (schedules.scheduleId = @scheduleId)

END

GO

