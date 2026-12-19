






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Schedule_SelectByID]

@scheduleId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT  schedules.* ,CONCAT( CONCAT(monthes.monthNameEN,'-'), schedules.year) 'scheduleName'
,CONCAT( CONCAT(monthes.monthName,'-'), schedules.year) 'scheduleNameAr'
FROM            schedules
inner join monthes
on monthes.monthNo = schedules.monthNo 
where scheduleId=@scheduleId

END

GO

