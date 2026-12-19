






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Visit_SearchDistrict]

@employeeId bigint =-1,
@scheduleId bigint =-1


AS
BEGIN
	SET NOCOUNT ON;


SELECT     distinct   districts.districtId, districts.districtName
FROM            districts INNER JOIN
                         outlets ON districts.districtId = outlets.districtId INNER JOIN
                         visits ON outlets.outletId = visits.outletId
WHERE       (@employeeId = - 1 OR visits.employeeId = @employeeId) 
			AND(@scheduleId = - 1 OR visits.scheduleId = @scheduleId) 
			AND visits.isActive = 1

END

GO

