



-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Schedule_NameEN_ById]
	-- Add the parameters for the stored procedure here
@scheduleID		int
AS
BEGIN
SELECT        schedules.scheduleId, monthes.monthNameEN+' '+ Cast(schedules.year as nvarchar) as Expr1
FROM            schedules INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
WHERE        (schedules.isActive = 1)
And scheduleId=@scheduleID

END

GO

