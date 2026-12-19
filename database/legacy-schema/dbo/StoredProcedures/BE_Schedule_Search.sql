






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Schedule_Search]

@monthNo bigint = -1,
@year bigint =-1,
@isActive bit  = 1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        schedules.scheduleId, schedules.monthNo, schedules.year, schedules.isActive, schedules.remarks, monthes.monthName
FROM            schedules INNER JOIN
                         monthes ON schedules.monthNo = monthes.monthNo
	
	WHERE        (@monthNo = - 1 OR schedules.monthNo = @monthNo) 
			AND (@year = - 1 OR schedules.year = @year) 
			AND (schedules.isActive  = @isActive)
			order by schedules.year asc, monthes.monthNo asc

END

GO

