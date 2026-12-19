






CREATE PROCEDURE [dbo].[BE_Schedule_SelectAll]
AS
	SET NOCOUNT ON;
SELECT        schedules.* ,CONCAT( CONCAT(monthes.monthNameEN,'-'), schedules.year) 'scheduleName'
,CONCAT( CONCAT(monthes.monthName,'-'), schedules.year) 'scheduleNameAr'
FROM            schedules
inner join monthes
on monthes.monthNo = schedules.monthNo
order by schedules.year, monthes.monthNo ASC

GO

