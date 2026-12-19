






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_District_ReviewVisit]

@dateFrom Datetime = null,
@dateTo Datetime = null,
@cityId bigint = -1,
@regionId bigint = -1,
@districtId bigint = -1,
@employeeId bigint =-1,
@StatusId bigint =-1,
@outletName nvarchar(255) = null,
@outletTypeId bigint = -1,
@chainId bigint =-1

AS
BEGIN
	SET NOCOUNT ON;
SELECT        distinct outlets.districtId, districts.districtName
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         districts ON outlets.districtId = districts.districtId INNER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId INNER JOIN
                         chains ON outlets.chainId = chains.chainId INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId INNER JOIN
                         regions ON districts.regionId = regions.regionId INNER JOIN
                         cities ON regions.cityId = cities.cityId INNER JOIN
                         employees ON visits.employeeId = employees.employeeId
WHERE  (@cityId = - 1 OR cities.cityId = @cityId)
AND (@regionId = - 1 OR regions.regionId = @regionId)
AND (@districtId = - 1 OR outlets.districtId = @districtId)  
AND (@employeeId = - 1 OR visits.employeeId = @employeeId) 
AND(@StatusId = - 1 OR visitDetails.statusId = @StatusId) 
AND(@outletTypeId = - 1 OR outlets.outletTypeId = @outletTypeId)
AND(@chainId = - 1 OR chains.chainId = @chainId)
AND( (visitDetails.endTime >= @dateFrom and visitDetails.endTime<=@dateTo ) OR (visitDetails.endTime >= @dateFrom and @dateTo is null) OR (visitDetails.endTime <= @dateTo and @dateFrom is null) OR (@dateFrom is null and @dateTo is null) )
AND (@outletName IS NULL OR outlets.outletName LIKE '%' + @outletName + '%' OR @outletName IS NULL OR outlets.outletNameEN LIKE '%' + @outletName + '%')
AND visits.isActive = 1
                      

END

GO

