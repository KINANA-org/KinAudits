-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_Visits_SelectOutletsByDistrictAndEmployee]
	-- Add the parameters for the stored procedure here
		@districtID bigint,
	@employeeId bigint

    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT DISTINCT outlets.outletName, outlets.outletId, outlets.outletAddress, outlets.districtId, outlets.outletImagePath, outletTypes.outletTypeName, outletTypes.outletTypeId, isNull(chains.chainId,0), isNull(chains.chainName,'---')
FROM            visits INNER JOIN
                         outlets ON visits.outletId = outlets.outletId INNER JOIN
                         outletTypes ON outlets.outletTypeId = outletTypes.outletTypeId  INNER JOIN
                         visitDetails ON visits.visitId = visitDetails.visitId  INNER JOIN
                         schedules ON visits.scheduleId = schedules.scheduleId
						 Left JOIN chains ON outlets.chainId = chains.chainId
where          visits.employeeId=@employeeId AND outlets.districtId=@districtID And (visitDetails.statusId <> 3) and visits.isActive=1
               		AND schedules.monthNo=(SELECT MONTH(GETDATE())) 
			  AND schedules.year=(SELECT YEAR(GETDATE()))

END

GO

